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

/// European Portuguese plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.pt, n, one: one, other: other);

/// Português europeu (pt-PT). Formal address without "você": imperative in
/// the third person and "o seu / a sua", as Android and most apps in
/// Portugal do.
class StringsPt extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Só há sol nas horas em que a app não planeia nada ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Provavelmente não vai haver muito mais sol ${isToday ? 'nos próximos dias' : 'nos dias seguintes'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Termoacumulador: deixe-o aquecer nas suas horas baratas ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Termoacumulador: deixe-o aquecer nas horas mais baratas ($window).";
  @override
  String get boilerZonderPanelen =>
      "Termoacumulador: deixe-o aquecer nas horas mais baratas.";
  @override
  String get boilerVoetZonderPanelen =>
      "Não regule o termoacumulador abaixo de 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "O início mudou: a notificação ${_das(tijd)} foi cancelada.";
  @override
  String get pHerinneringMislukt =>
      "Não foi possível definir o lembrete. Tente novamente.";
  @override
  String get pHeroAllesGeregeld =>
      "Tudo tratado por hoje.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Lembrar-me amanhã ${_as(tijd)}";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Vai receber uma notificação amanhã ${_as(tijd)}.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: ainda é cedo demais para o temporizador — defina-o amanhã a partir ${_das(tijd)}.';
  @override
  String get fSpecialAlVoorbij =>
      "Essa hora de fim já passou hoje. Escolha uma hora mais tarde.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Com $scheme, a eletricidade que injeta vale mais ou menos o mesmo que a que usa em casa. A hora conta então sobretudo pelo sol, não pelo seu dinheiro. As horas de sol mantêm-se.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Com $scheme recebe pela eletricidade que injeta uma tarifa fixa mais alta do que o preço da rede. Usá-la em casa não poupa dinheiro, até o regime acabar.";
  @override
  String get terugleverenLevertNiets =>
      "Aqui não recebe nada pela eletricidade que injeta na rede. Cada kWh que usa em casa poupa o preço inteiro.";
  @override
  String get terugleverenMinder =>
      "Aqui recebe pela eletricidade que injeta menos do que custa a da rede. Por isso, usá-la em casa compensa.";
  @override
  String get terugkoopEigen =>
      "Aqui o pagamento pela eletricidade injetada está no seu próprio contrato com o comercializador. Introduza-o nos seus preços ($instellingen → $stroomEnPrijs) e a app mostra quanto vale usar a sua própria energia.";
  @override
  String get regelPiekNetbedrijf =>
      "Uma parte dos custos de rede depende de quanta eletricidade usa ao mesmo tempo. O seu operador de rede decide como isso é medido. Muitos aparelhos grandes ao mesmo tempo costumam encarecê-la.";
  @override
  String get regelPiekBlokken =>
      "Uma parte dos custos de rede depende da sua potência acordada por bloco horário. É a média dos seus cinco quartos de hora mais altos por bloco, medidos de outubro a setembro. Acima dela, paga um extra pelo excesso. Muitos aparelhos grandes ao mesmo tempo encarecem-na. Pode pedir ao operador de rede para alterar a sua potência acordada.";
  @override
  String get piekNotitieAlgemeen =>
      "Um após o outro, não ao mesmo tempo: assim o seu consumo mais alto fica baixo, e com ele uma parte dos custos de rede.";
  const StringsPt();

  /// pt-PT plural: only 1 is singular ("0 dias", "1 dia", "2 dias").
  static String _n(int n, String one, String other) =>
      _plural(n, one: '$n $one', other: '$n $other');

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
  String get deelKnop => 'Partilhar com a família';
  @override
  String get deelOnderwerp => 'Plano solar do SunMoment';
  @override
  String get deelVoet =>
      'Estimativa com base na previsão do tempo, via SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Sol' : 'Sol e nuvens'} ${isToday ? 'hoje' : 'amanhã'}, '
      'melhor hora: $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: ligar já, termina por volta ${_das(klaar)}.'
      : '$naam: início ${_as(start)}, termina por volta ${_das(klaar)}.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Hoje' : 'Amanhã'} não há boa hora para os aparelhos grandes.';
  @override
  String get geenVerwachting =>
      'Ainda não há previsão para este dia. Volte a ver mais tarde.';
  @override
  String get bewaarDeWas =>
      'Se não puder esperar: sobretudo eletricidade da rede. Se puder, escolha o programa eco: gasta menos eletricidade.';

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
      'nesse dia há mais sol, aprox.\u00A0$venster '
      '(${onzeker ? 'ainda incerto' : 'estimativa'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Provavelmente não vai haver muito mais sol '
      '${isToday ? 'nos próximos dias' : 'nos dias seguintes'}. Se a roupa '
      'não puder esperar, ${isToday ? 'hoje' : 'amanhã'} (aprox.\u00A0'
      '$venster) é a melhor hipótese (em parte com o seu sol).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Deixe a roupa para ${weekdagLang(weekday)}${onzeker ? ' (ainda incerto)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Melhor hipótese: $venster';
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
      'Mais sol: $venster. Ainda incerto: veja a app nessa manhã.';
  @override
  String get weerdata =>
      'Dados meteorológicos: Deutscher Wetterdienst (DWD), modelo mundial ICON, licença CC BY 4.0, convertidos pelo SunMoment em ficheiros meteorológicos próprios (Bunny.net). No Android, por vezes como reserva via Bright Sky. Para alguns locais também DMI (HARMONIE DINI) e ECMWF (IFS open data), licença CC BY 4.0, e nos Estados Unidos NOAA (HRRR). Convertidos em energia solar pelo SunMoment. Ano solar típico por local: PVGIS, © União Europeia.';
  @override
  String get opnieuw => 'Tentar novamente';
  @override
  String get brandveilig =>
      'Por segurança, é melhor não pôr aparelhos a trabalhar enquanto dorme ou está fora de casa. Use o temporizador só se for seguro para o seu aparelho. Tenha um detetor de fumo a funcionar.';
  @override
  String get teZonnig => 'Previsão demasiado soalheira';
  @override
  String get klopte => 'Acertou';
  @override
  String get teSomber => 'Previsão demasiado sombria';
  @override
  String get bedanktKalibratie => 'Obrigado. A previsão vai ajustar-se.';
  @override
  String get batterijNotitie =>
      'Com uma bateria doméstica, a hora importa menos: a bateria já guarda o excedente.';
  @override
  String get stekkerbatterijNotitie =>
      'Com uma bateria plug-in, a hora continua a compensar: ao aquecer a água, a máquina de lavar roupa e a de lavar loiça gastam muito mais do que a bateria fornece.';
  @override
  String get capaciteitNotitie =>
      'Uma de cada vez, não ao mesmo tempo: assim o seu pico de consumo, que conta para a tarifa de capacidade (Flandres), fica baixo.';
  @override
  String get piekNotitie =>
      'Um após o outro, não ao mesmo tempo: assim o seu pico mais alto do mês fica baixo.';
  @override
  String verouderdeData(String tijd) =>
      'Sem ligação — esta é a previsão de $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Ainda não há nova previsão — esta é a previsão de $tijd.';
  @override
  String get taalEnWeergave => 'Idioma e aspeto';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Uma orientação pode ter no máximo $max painéis. Retire primeiro painéis das partes do telhado.';
  @override
  String get taalMeertalig => 'Idioma / Language';
  @override
  String get waarPanelen => 'Onde estão os seus painéis?';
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
  String get geenAutoBoiler => 'Sem carro nem termoacumulador';
  @override
  String get omvormerVraag => 'Potência do seu inversor';
  @override
  String get omvormerUitleg => 'Quantos watts pode o seu kit fornecer? '
      'Encontra este valor no inversor ou no manual.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n painel', other: '$n painéis');
  @override
  String get timerBereikHint =>
      'Veja até que número chega, por exemplo 24 h.';
  @override
  String get checkGeplandUit =>
      'Nenhuma notificação da manhã agendada: está desligada. Ative-a em '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Nenhuma notificação da manhã agendada: o telemóvel está num fuso '
      'horário diferente do dos seus painéis.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Última atualização automática: $tijd. Foi há demasiado '
      'tempo: o Android está a restringir a app.';
  @override
  String actieTimerGezet(String apparaat) =>
      '$apparaat: temporizador definido';
  @override
  String get alleenStekker => 'Só painéis plug-in';
  @override
  String get stekkerStand => 'Como estão montados?';
  @override
  String get dakRechtop => 'Na vertical (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Mais tarde: $naam ${_as(tijd)}';
  @override
  String get heroAllesAan => 'Tudo ligado. O resto acontece sozinho.';
  @override
  String get statusStraks => 'Mais tarde';
  @override
  String get statusVoorbij => 'Já passou';
  @override
  String boilerKlok(String from, String to) =>
      'Termoacumulador: acerte o relógio programador para $from⁠–⁠$to. Essa hora serve para as próximas semanas.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Termoacumulador: acerte agora o relógio programador para $from⁠–⁠$to.'
      '${clockChanged ? ' A hora mudou uma hora.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Feito';
  @override
  String get boilerKlokSeizoen =>
      'Termoacumulador: pouco sol nestas semanas. Deixe-o aquecer durante a noite.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Sol suficiente hoje.' : 'Sol suficiente amanhã.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Algum sol para o termoacumulador ${today ? 'hoje' : 'amanhã'}: o resto vem da rede.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Sobra pouco sol para o termoacumulador ${today ? 'hoje' : 'amanhã'}: usa eletricidade da rede.';
  @override
  String stapVan(int n, int total) => 'Passo $n de $total';
  @override
  String besparingKop(String amount) => 'Cerca de $amount por ano';
  @override
  String get besparingModelKort =>
      'A partir de 2027, se a máquina de lavar roupa, a de lavar loiça e a '
      'de secar trabalharem com a sua energia solar (família média).';
  @override
  String get besparingModelExtra =>
      'Com um termoacumulador elétrico ou um carro elétrico, pode chegar a '
      '40⁠–⁠370 € por ano.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'A máquina de lavar roupa, a de lavar loiça e a de secar podem, juntas, '
      'passar cerca de $kwh kWh por ano para as horas de sol. Um kWh '
      'que consome vale cerca de $gap mais do que um que injeta na rede.';
  @override
  String get besparingAlgemeenExtra =>
      'Com um termoacumulador elétrico ou um carro elétrico, pode ser muito mais.';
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
      "O carro e o termoacumulador fazem parte da versão completa.";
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
      ? 'Os painéis estão agora virados a norte, como é habitual neste local.'
      : 'Os painéis estão agora virados a sul, como é habitual neste local.';
  @override
  String avondmeldingAan(String hhmm) =>
      'A notificação da noite está agora ligada ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'ontem ${_as(tijd)}';

  @override
  String get wasmachine => 'Máquina de lavar';
  @override
  String get vaatwasser => 'Máquina de lavar loiça';
  @override
  String get wasdroger => 'Máquina de secar';

  @override
  String eindtijd(String tijd) => 'Defina a hora de fim para ${_a(tijd)}';
  @override
  String startOm(String tijd) => 'Ligue ${_as(tijd)}';
  @override
  String get momentVoorbij =>
      'Tarde demais para um ciclo completo com sol.';
  @override
  String get zetNuAan => 'Ligue agora';
  @override
  String get geenApparaten =>
      'Escolha em $instellingen → $grpApparaten que aparelhos quer planear.';
  @override
  String get drogerNaThuiskomst =>
      'Só planeamos a máquina de secar quando há alguém em casa, e segundo as suas definições não está ninguém em casa na parte mais soalheira do dia.';
  @override
  String get alleenAlsThuis =>
      'Só planeamos estes aparelhos quando há alguém em casa, e segundo as suas definições não está ninguém em casa na parte mais soalheira do dia.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Ainda é cedo demais para o seu temporizador. Defina-o amanhã, a partir ${_das(tijd)}.'
      : 'Ainda é cedo demais para o seu temporizador. Defina-o a partir ${_das(tijd)}.';
  @override
  String get timerMorgenochtend =>
      'Ainda é cedo demais para o seu temporizador. Defina-o amanhã de manhã.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0hora', other: '$h\u00A0horas');
    // Review 24: a half hour in words, as NL, EL and AR do.
    if (h == 0) return 'meia hora';
    return '$h,5\u00A0horas';
  }

  @override
  String urenKort(int h) => '$h h';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'O melhor momento para os seus aparelhos';
  @override
  String get welkomUitleg =>
      "De manhã, a app diz-lhe para quantas horas pôr o temporizador. Se tiver painéis solares, num dia de sol o aparelho funciona então com o seu próprio sol: a eletricidade dos seus próprios painéis. Se tiver horas baratas, a app indica-lhas.";
  @override
  String get welkomAutoBoiler => "Também funciona para o seu carro elétrico e o termoacumulador.";
  @override
  String get besparingModel =>
      'A partir de 2027, uma família média com painéis solares poupa cerca de '
      '10⁠–⁠70 € por ano (estimativa) ao pôr a máquina de lavar roupa, a de '
      'lavar loiça e a de secar a trabalhar com a sua energia solar. Com um '
      'termoacumulador elétrico ou um carro elétrico, pode chegar a '
      '40⁠–⁠370 € por ano.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'A máquina de lavar roupa, a de lavar loiça e a de secar podem, juntas, '
      'passar cerca de 50⁠–⁠220 kWh por ano para as horas de sol. '
      'Um kWh que consome vale cerca de $gap mais do que um que injeta na '
      'rede. Isso dá cerca de $perYear por ano. Com um termoacumulador '
      'elétrico ou um carro elétrico, pode ser muito mais.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
        Currency.eur => '$amount €',
        Currency.chf => '$amount CHF',
        Currency.gbp => '$amount £',
        Currency.dkk => '$amount DKK',
      };
  @override
  String get besparingZonderBedrag =>
      'A máquina de lavar roupa, a de lavar loiça e a de secar podem, juntas, '
      'passar cerca de 50⁠–⁠220 kWh por ano para as horas de sol. '
      'O que isso poupa depende da diferença entre o preço da sua eletricidade '
      'e o que recebe pela eletricidade que injeta.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Com $scheme, a eletricidade que injeta é descontada da que retira da '
      'rede. Usar o sol poupa então pouco na fatura, até o regime acabar.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Ainda tem o regime antigo ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Está fechado a novos sistemas. Ative isto se o seu sistema ainda estiver abrangido: a app passa a contar com ele.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Ligado: a app deixa de dar conselhos de dinheiro, porque com este regime a hora pouco muda a fatura. As horas de sol ficam.';
  @override
  String get land => 'País';
  @override
  String get plaats => 'Localidade';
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
  String get stap1Titel => 'Onde estão os seus painéis?';
  @override
  String get stap1Uitleg => "Para o tempo e os preços da eletricidade da sua zona. Sem morada, sem GPS: basta uma localidade próxima.";
  @override
  String get weerdataKort =>
      'Tempo: DWD (CC BY 4.0), convertido em energia solar pelo SunMoment.';
  @override
  String get opbrengstLink =>
      'A estimativa está certa? Introduza a produção de ontem';
  @override
  String get ritmeVraag => 'Com que frequência quer uma notificação?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Cerca de 2 vezes por semana',
        NudgeRhythm.some => 'Cerca de 3 vezes por semana',
        NudgeRhythm.every => 'Todos os dias de sol',
      };
  @override
  String get ritmeUitleg =>
      'A app escolhe o mais soalheiro dos próximos dias. Uma só notificação serve para todos os seus aparelhos.';
  @override
  String get meldingSub => 'Nos dias com mais sol.';
  @override
  String startRond(String tijd) => 'Começa por volta ${_das(tijd)}';
  @override
  String get thuiskomVraag => 'A que horas costuma chegar alguém a casa?';
  @override
  String get thuiskomWisselt => 'Varia';
  @override
  String get thuiskomAnderUur => 'Outra hora…';
  @override
  String get thuiskomUitleg =>
      'Assim a roupa está lavada quando chega a casa, ainda com sol. A máquina de secar só trabalha quando há alguém em casa.';
  @override
  String proefNog(int days) => _plural(days, one: 'Período de teste: falta $days dia', other: 'Período de teste: faltam $days dias');
  @override
  String proefEindigtOm(String tijd) =>
      "Período de teste: termina hoje ${_as(tijd)}";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Período de teste: termina amanhã ${_as(tijd)}";
  @override
  String get proefVoorbijTitel => 'O seu período de teste gratuito terminou';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Comprar' : 'Comprar por $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Já comprou? Recupere a sua compra.";
  @override
  String get gekocht => 'Compra concluída. Obrigado pelo seu apoio.';
  @override
  String get koopMislukt =>
      'A compra não foi concluída. Tente novamente mais tarde.';
  @override
  String get koopWacht =>
      'O seu pagamento ainda está a ser processado. Isto pode demorar um pouco.';
  @override
  String get winkelWeg =>
      'De momento não é possível aceder à Play Store. Abra a Play Store, confirme que tem sessão iniciada e tente novamente.';
  @override
  String get geenAankoop =>
      "Não foi encontrada nenhuma compra nesta Conta Google. Comprou com outra conta? Escolha essa conta na Play Store e toque novamente.";
  @override
  String get huisTitel => 'Família';
  @override
  String get huisUitleg =>
      'Ligue os telemóveis da sua casa. O cartão da semana passa a contar os ciclos com sol de todos, e vê o que outra pessoa já ligou. Tudo é encriptado; nós não o conseguimos ler.';
  @override
  String get huisStart => 'Mostrar o meu código';
  @override
  String get huisCodeUitleg =>
      'Envie este código para o outro telemóvel e introduza-o lá em Definições, depois App, depois Família, depois Tenho um código. Não o partilhe com mais ninguém: quem tiver o código vê o seu local e as suas definições e pode alterar o que partilham.';
  @override
  String get huisCodeDelen => 'Partilhar código';
  @override
  String get huisHebCode => 'Tenho um código';
  @override
  String get huisCodeVeld => 'Código da sua família';
  @override
  String get huisCodeFout =>
      'Este código não está correto. Toque em «$huisScan» e aponte a câmara para o código QR do outro telemóvel, ou copie o código completo e toque em «$huisPlakken».';
  @override
  String get huisCodeEigen =>
      'Este é o código deste telemóvel. Introduza o código do outro telemóvel.';
  @override
  String get huisKoppelenMislukt =>
      'Não foi possível ligar. Verifique a ligação à internet e tente novamente.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Não há nenhum código de ligação na área de transferência. Copie o código completo e cole novamente.';
  @override
  String get huisBezigBijwerken =>
      'A atualizar…';
  @override
  String get huisPlakken => 'Colar';
  @override
  String get huisKoppelen => 'Ligar';
  @override
  String get huisWelGekoppeld => 'Ligado.';
  @override
  String get huisOntkoppelen => 'Desligar';
  @override
  String get huisOntkoppelenVraag =>
      'Desligar? Os outros telemóveis deixam de ver os seus ciclos. O que já chegou fica.';
  @override
  String get huisNietGekoppeld => 'Não ligado';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: código de ligação';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Ainda não ligado. Partilhe o código com o outro telemóvel.'
      : 'Ligado a ${_n(others, 'outro telemóvel', 'outros telemóveis')}';
  @override
  String huisLaatst(String when) => 'Última atualização: $when';
  @override
  String huisBericht(String code) =>
      'Ligue o seu SunMoment ao meu: Definições, depois App, depois Família, depois Tenho um código. Não partilhe este código com mais ninguém.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Juntos: ${_n(runs, 'ciclo', 'ciclos')} com energia solar esta semana';
  @override
  String get widgetProefVoorbij => 'Teste gratuito terminado · abra o SunMoment';
  @override
  String get volledigTitel => 'SunMoment versão completa';
  @override
  String get eenmalig => 'Pague uma vez, sem subscrição.';
  @override
  String get geenPlaatsGevonden =>
      'Nenhuma localidade encontrada. Experimente uma localidade maior perto de si.';
  @override
  String get schattingBewolking =>
      'A nossa fonte meteorológica não tem medições de luz solar aqui. Estimamos o sol a partir da nebulosidade, por isso é menos preciso.';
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
        'E',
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
        'Este',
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
      'Por exemplo este e oeste, ou um telhado plano e um inclinado.';
  @override
  String dakvlak(int n) => 'Parte do telhado $n';
  @override
  String get dakvlakToevoegen => 'Adicionar lado';
  @override
  String get dakvlakWeghalen => 'Remover lado';
  @override
  String get weergave => 'Aspeto';
  @override
  String get themaSysteem => 'Igual ao telemóvel';
  @override
  String get themaLicht => 'Claro';
  @override
  String get themaDonker => 'Escuro';
  @override
  String get verdelingVraag => 'Quantos painéis há em cada lado?';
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
      'Se preencher este campo, a app calcula com mais precisão para os seus painéis. Quantos kWh produziram no ano passado? Está na app do seu inversor.';
  @override
  String get jaarOpbrengstKort => 'Produção do ano passado (opcional)';
  @override
  String get jaarOpbrengstFout =>
      'Introduza o número inteiro, por exemplo 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'É um número invulgar para estes painéis. Verifique o número de zeros.';
  @override
  String get batterijVraag => 'Tem uma bateria para a sua energia solar?';
  @override
  String get batterijNee => 'Não';
  @override
  String get batterijThuis => 'Bateria doméstica';
  @override
  String get batterijStekker => 'Bateria plug-in';
  @override
  String get batterijStekkerUitleg => 'Tem as duas? Então escolha as duas.';
  @override
  String get stap3Titel => 'Que aparelhos quer pôr a trabalhar com o sol?';
  @override
  String get timerVraag =>
      'Que tipo de temporizador tem a sua máquina de lavar roupa?';
  @override
  String get timerVraagVaatwasser =>
      'Que tipo de temporizador tem a sua máquina de lavar loiça?';
  @override
  String get zelfdeTimerVaatwasser =>
      'A máquina de lavar loiça tem o mesmo temporizador que a de lavar roupa';
  @override
  String get timerVraagDroger =>
      'Que tipo de temporizador tem a sua máquina de secar?';
  @override
  String get zelfdeTimerDroger =>
      'A máquina de secar tem o mesmo temporizador que a de lavar';
  @override
  String get eigenApparaatToevoegen => 'Adicionar um aparelho seu';
  @override
  String get eigenApparaatAanpassen => 'O seu aparelho';
  @override
  String get eigenVoorbeelden => 'Escolha rápida:';
  @override
  String get eigenNaam => 'Nome';
  @override
  String get eigenNaamHint => 'Ex.: máquina do pão';
  @override
  String get eigenVermogen =>
      'Quantos watts? Veja a etiqueta do aparelho.';
  @override
  String get eigenDuur => 'Quanto tempo funciona?';
  @override
  String get eigenPiekDuur => 'Quanto tempo dura a parte que mais consome?';
  @override
  String get eigenPiekVraag => 'Quando gasta mais energia?';
  @override
  String get eigenPiekGelijk => 'Mais ou menos o mesmo o tempo todo';
  @override
  String get eigenPiekBegin => 'Sobretudo no início (a aquecer)';
  @override
  String get eigenTimerVraag => 'Que tipo de temporizador tem?';
  @override
  String get eigenWegVraag => 'Pode trabalhar sem ninguém em casa?';
  @override
  String get eigenNietVoor =>
      'Não serve para aquecedores, placas, fritadeiras ou ferros de engomar: esses não devem estar ligados sem ninguém por perto.';
  @override
  String get weghalen => 'Remover';
  @override
  String get wijzigingenBewaren => 'Guardar as alterações?';
  @override
  String get weggooien => 'Descartar';
  @override
  String get voorbeeldEbike => 'Bateria da e-bike';
  @override
  String get voorbeeldOntvochtiger => 'Desumidificador';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000} ${(w % 1000).toString().padLeft(3, '0')}' : w} W';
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
    if (h == 0) return '$m min';
    return m == 0 ? '$h h' : '$h h $m min';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Fim em … h';
  @override
  String get timerStartOver => 'Início em … h';
  @override
  String get timerEindtijd => clockTexts('Hora de fim (ex.: termina às 14:00)');
  @override
  String get timerGeen => 'Sem temporizador';
  @override
  String get timerBereik => 'Até quantas horas vai o seu temporizador?';
  @override
  String get thuisVraag =>
      'Costuma estar alguém em casa durante o dia para ligar os aparelhos?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Sim: a app escolhe para cada aparelho a hora com mais sol. Pode '
          'ligá-lo à mão, ou usar o temporizador. A máquina de secar também '
          'pode trabalhar durante o dia.'
      : 'Não: a máquina de lavar roupa e a de lavar loiça recebem uma '
          'definição de temporizador, para trabalharem ao sol enquanto está '
          'fora. A máquina de secar espera até estar em casa: é mais seguro '
          'estar presente enquanto trabalha. Com a notificação da noite, sabe '
          'na véspera como definir o temporizador.';
  @override
  String get infoStekkerTitel => 'O que são painéis plug-in?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Um kit solar plug-in (de varanda) é composto por alguns painéis que se ligam '
      'diretamente a uma tomada. ${general ? 'Quantos watts são permitidos varia de país para país.' : 'Juntos podem fornecer no máximo $watts watts.'}\n\n'
      'Em «$omvormerVraag», escolha quantos watts o seu kit pode fornecer. '
      'Também tem painéis no telhado? Então isso só conta para os painéis '
      'plug-in, não para o telhado.';
  @override
  String get infoBatterijTitel => 'Bateria doméstica ou bateria plug-in?';
  @override
  String get infoBatterij =>
      'Bateria doméstica: uma bateria grande (muitas vezes de 5 a 15 kWh) '
      'ligada por um instalador. Guarda grande parte da sua energia solar '
      'durante o dia.\n\n'
      'Bateria plug-in: uma bateria mais pequena (muitas vezes de 1 a 3 kWh) '
      'que se liga diretamente a uma tomada. Normalmente fornece no máximo '
      '800 watts. Quantos watts são permitidos varia de país para país.\n\n'
      'Pode ter as duas. Então escolha as duas.\n\n'
      'O que muda na app? Com uma bateria doméstica, a hora importa menos: a '
      'bateria já guarda o excedente. Só com uma bateria plug-in, a hora '
      'continua a compensar: ao aquecer a água, uma máquina de lavar gasta '
      'cerca de 2000 watts, muito mais do que a bateria fornece.\n\n'
      'Falha de energia? Uma bateria só mantém a casa a funcionar se foi instalada com uma ligação de backup. Pergunte ao seu instalador.';
  @override
  String get infoThuisTitel => 'Porquê esta pergunta?';
  @override
  String get infoThuis =>
      'A sua resposta muda o plano assim:\n\n'
      '• Sim: a app escolhe para cada aparelho a hora com mais sol. Pode '
      'ligá-lo à mão, ou usar o temporizador.\n\n'
      '• Não: a máquina de lavar roupa e a de lavar loiça recebem uma '
      'definição de temporizador, para trabalharem ao sol enquanto está fora. '
      'A app só planeia a máquina de secar para quando está em casa: é mais '
      'seguro estar presente. Com a notificação da noite, sabe na véspera '
      'como definir o temporizador.\n\n'
      '• Durante o dia, o frigorífico, o router e outros aparelhos também usam a eletricidade solar. '
      'Assim sobra menos para a máquina de lavar roupa. '
      'Com alguém em casa, esse consumo é maior: a app conta com cerca de 400\u00A0watts; caso contrário, 250\u00A0watts. '
      'Por isso a app planeia então com um pouco mais de cuidado.';
  @override
  String get auto2Vraag => "Também carrega um segundo carro elétrico em casa?";
  @override
  String get auto2ThuisVraag => "Quando está o segundo carro em casa durante o dia?";
  @override
  String get auto2Uitleg =>
      "O segundo carro recebe o sol que sobra enquanto o primeiro carrega. As horas baratas e a notificação ficam com o primeiro carro.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Segundo carro: defina a corrente de carga para $amps\u00A0A, ${_das(from)} ${_as(to)}. Cerca de $kwh\u00A0kWh do seu telhado.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Segundo carro: afinal está em casa? Então ${_das(from)} ${_as(to)}, a $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Segundo carro: hoje sobra pouco sol depois do primeiro carro."
      : "Segundo carro: amanhã vai sobrar pouco sol depois do primeiro carro.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Carro: defina o carregador ou a app do carro para $amps A (corrente de carga), ${_das(from)} ${_as(to)}. Cerca de $kwh kWh do seu telhado.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'Carro e termoacumulador'
          : (car ? 'Carro elétrico' : 'Termoacumulador');
  @override
  String get autoNiet =>
      'Carro: hoje já não há sol suficiente. Carregue quando lhe der jeito.';
  @override
  String get autoVoorbij =>
      'Carro: o sol de hoje acabou. Carregue quando lhe der jeito.';
  @override
  String get boilerVoet =>
      "Pouca água quente no inverno? Acrescente um segundo bloco à noite. Não regule o termoacumulador abaixo de 60 °C.";
  @override
  String get autoVraag => 'Carrega um carro elétrico em casa?';
  @override
  String get autoGeen => 'Não';
  @override
  String get auto1Fase => 'Sim, monofásico (1\u00A0fase)';
  @override
  String get auto3Fasen => 'Sim, trifásico (3\u00A0fases)';
  @override
  String get ampVraag =>
      "Com quantos amperes por fase carrega o seu carro? Escolha o valor mais baixo entre o carro e o carregador.";
  @override
  String get boilerVraag =>
      'Tem um termoacumulador com relógio programador ou uma bomba de calor com depósito de água quente?';
  @override
  String get boilerGeen =>
      "Não, ou não sei";
  @override
  String get boilerElektrisch => 'Termoacumulador elétrico';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Termoacumulador solar com apoio elétrico';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Bomba de calor (água quente) com programa horário próprio";
  @override
  String get ja => 'Sim';
  @override
  String get nee => 'Não';
  @override
  String get meldingKnop => 'Avisar-me nos dias de sol';
  @override
  String get zonderMelding => 'Mostrar o meu plano';
  @override
  String get verder => 'Seguinte';
  @override
  String get terug => 'Voltar';
  @override
  String get klaar => 'Concluído';

  @override
  String get instellingen => 'Definições';
  @override
  String get meldingen => 'Notificações';
  @override
  String get ochtendmelding => 'Notificação da manhã';
  @override
  String get tijdOchtendmelding => 'Hora da notificação da manhã';
  @override
  String get tijdAvondmelding => 'Hora da notificação da noite';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Escolha uma hora a partir das 16:00. Desaparece à meia-noite; depois o plano está na app.');
  @override
  String get avondmelding => 'Notificação da noite: plano para amanhã';
  @override
  String get privacyBronnen => 'Privacidade e fontes';
  @override
  String get privacyTekst =>
      'Não precisa de conta, e a app não nos envia nada que possamos ler. Só recebemos as mensagens de feedback que nos enviar.\n\nPara o tempo, é o próprio telemóvel que pede uma previsão (dados de serviços meteorológicos como o alemão DWD). A previsão é para o seu próprio local, e a app combina-a com os seus painéis, o seu telhado e os seus aparelhos. Em todos os países, a app pede-a primeiro aos nossos próprios ficheiros meteorológicos na Bunny.net (uma empresa europeia). Para manter a sua localização privada, o telemóvel descarrega aí o tempo de uma região grande. Dela, o próprio telemóvel escolhe a previsão para o seu local, um quadrado de cerca de 10 km. Assim ninguém sabe onde mora, e a previsão continua a ser local. Se os nossos ficheiros meteorológicos falharem, um telemóvel Android pede-a à Bright Sky. A app envia então a sua localização, arredondada a uma zona de cerca de 10 km. Como em qualquer pedido pela internet, o serviço meteorológico consultado vê o seu endereço IP.\n\nNo iPhone ou no iPad, a app pede o tempo só aos nossos próprios ficheiros meteorológicos na Bunny.net, em todos os países.\n\nSe não ligar a sua família, todas as suas definições ficam no seu telemóvel. Se ligar a sua família, os seus próprios ciclos passam encriptados pelo nosso pequeno script na Bunny.net; nós não os conseguimos ler. Se ligar a sua família, as definições da sua casa também seguem encriptadas (como a sua localidade, telhado, aparelhos e contrato), para que alguém da família as possa adotar com um botão. Nós não as conseguimos ler. Segue também a indicação do aparelho que marcou hoje como «Já feito». Isso nunca conta como poupança.\n\nCom um contrato dinâmico, o telemóvel também descarrega da Bunny.net o ficheiro de preços da sua zona de preço. Na Austrália (exceto a Austrália Ocidental e o Território do Norte), é o ficheiro da sua região do NEM. Na Dinamarca, se escolher o seu operador de rede, descarrega também o ficheiro de tarifas dele. A sua localidade não é enviada. Em cada pedido, também no Android, o serviço vê o seu endereço IP, como em qualquer site.';
  @override
  String get privacyTekstKoppelen =>
      "Se ligar um contador, um inversor ou uma bateria, o telemóvel só os lê enquanto a app está aberta: normalmente diretamente na sua rede Wi-Fi, em algumas marcas através do serviço do fabricante, com uma chave que cria lá. Essa chave só vai para esse fabricante, não para nós. Se ligar também a sua família, o endereço do aparelho (sem chave) e as suas medições seguem encriptados.";
  @override
  String get privacyVerklaring => 'Política de privacidade completa';
  @override
  String get ossLicenties => 'Licenças de código aberto';
  @override
  String get weerdataLicentie => 'Licença dos dados meteorológicos (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'As notificações do SunMoment estão desligadas. Ative-as nas definições da app.';

  @override
  String klaarRond(String tijd) =>
      'termina por volta ${_das(tijd)}, quando chega a casa';

  @override
  String get gedaan => 'Ligado';
  @override
  String get widgetMeerApparaten => 'Mais aparelhos';
  @override
  String mijlpaal(int n) =>
      'Marco: o seu $n.º ciclo com a sua própria energia solar.';
  @override
  String zonweek(int n) => n == 0
      ? 'Ainda nenhum ciclo com energia solar esta semana'
      : '${_n(n, 'ciclo', 'ciclos')} com energia solar esta semana';
  @override
  String get huisVol =>
      'Esta família está cheia: cabem 8 telemóveis. Os telemóveis antigos que não foram desligados ainda contam durante 90 dias. Não quer esperar? Toque em «$huisNieuweCode» e envie o código novo aos outros.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Não pode pagar agora? Use o SunMoment grátis.";
  @override
  String get gratisVragenTitel =>
      "Usar o SunMoment gratuitamente";
  @override
  String get gratisVragenUitleg =>
      "Todos merecem aproveitar bem o próprio sol ou as horas baratas, mesmo quando o dinheiro está apertado por uns tempos. Cada kWh da sua própria energia solar que usa é um kWh que não tira da rede. Por isso pode também usar o SunMoment gratuitamente. Tem acesso a tudo neste telemóvel, sem perguntas.";
  @override
  String get gratisVragenUitleg2 =>
      "Se a situação melhorar mais tarde, pode sempre comprar ou dar uma gorjeta ($instellingen → $volledigTitel). Assim ajuda também outras pessoas que não podem pagar.";
  @override
  String get gratisVragenJa =>
      "Usar gratuitamente";
  @override
  String get gratisGekozen =>
      "Está a usar o SunMoment gratuitamente. Ainda bem que está connosco.";
  @override
  String get gratisGekozenKort =>
      "Está a usar o SunMoment gratuitamente.";
  @override
  String get tochKopen =>
      "Comprar na mesma";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Pode comprar o SunMoment agora?";
  @override
  String get gratisVraagTekst =>
      "Já usa o SunMoment gratuitamente há algum tempo. Consegue pagar agora? Com uma compra ajuda a app a continuar, e ajuda outras pessoas que não podem pagar. Continuar gratuitamente também é possível; nesse caso nada muda.";
  @override
  String get gratisDoorgaan =>
      "Continuar grátis";
  @override
  String get nietMeerVragen =>
      "Não perguntar mais";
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
      'Este serviço baseia-se em dados e produtos do European Centre for Medium-Range Weather Forecasts (ECMWF). Fonte: www.ecmwf.int, licença CC BY 4.0, modificados pelo SunMoment. O ECMWF não se responsabiliza por erros ou falhas nos dados, pela sua disponibilidade nem por danos resultantes da sua utilização.';
  @override
  String get noaaBron => "Fonte: NOAA (HRRR), modificado";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Escolha a sua marca";
  @override
  String get koppelMerkNietInProef =>
      "Esta marca não faz parte deste teste. A app não a lê. Desligue-a aqui.";
  @override
  String get koppelMerkTijdelijkUit =>
      "O SunMoment desativou esta marca à distância, por agora. A app não lê este aparelho neste momento. Assim que a marca voltar a estar ativa, continua sozinha; não tem de fazer nada.";
  @override
  String get koppelNieuwereVersie =>
      "Estas ligações vêm de uma versão mais recente da app. Atualize a app para as alterar.";
  @override
  String get koppelModbusWaarschuwing =>
      "Leia isto antes de ligar o Modbus. O Modbus não tem palavra-passe. Se estiver ligado, qualquer aparelho da sua rede doméstica, também o de um convidado ou um aparelho infetado, pode ler o seu inversor e, em muitos modelos, também alterar definições. Escolha «só leitura» se o seu aparelho o tiver. Não abra no router nenhuma porta para este aparelho. Se um carregador ou um gestor de energia já usa Modbus, pergunte primeiro ao seu instalador. Volte a desligar o Modbus quando já não usar a ligação: desligar no SunMoment não o faz. Tem dúvidas? Deixe-o desligado; a app também funciona sem ligação.";
  @override
  String get koppelModbusZelfAan =>
      "Ligo-o eu";
  @override
  String get koppelModbusUit =>
      "Volte a desligar o Modbus no seu aparelho quando já não o usar.";
  @override
  String get koppelTesterMededeling =>
      "Está a testar uma versão de teste. Esta marca ainda não foi testada num aparelho real. A app só lê medições e não envia definições. Se tiver de ligar algo no seu aparelho, leia primeiro o aviso desse passo e volte a desligá-lo depois do teste se não o quiser manter. Nunca desligue uma palavra-passe para este teste. Se algo correr mal ou tiver dúvidas: pare e envie-nos um e-mail. Participar é gratuito e voluntário; pode parar sempre que quiser.";
  @override
  String get koppelVerslagUitleg =>
      "Com «Enviar relatório de teste» envia à Gala Apps: marca, modelo, firmware, porta e medições arredondadas. Sem endereço IP e sem número de série. Vemos também o nome e o endereço de e-mail ou número a partir do qual o envia. Usamo-lo para melhorar a ligação e para registar que uma marca funciona num aparelho real. Apagamos a sua mensagem o mais tardar após 12 meses; guardamos o relatório sem o seu nome e endereço. Enviar é voluntário; ao enviar dá o seu consentimento. Para retirar o consentimento ou pedir que apaguemos os seus dados, envie-nos um e-mail.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Que nome lhe dá a sua marca?";
  @override
  String get timerMerkIntro =>
      "De manuais que lemos. Toque na sua marca.";
  @override
  String timerMerkNaam(String naam) =>
      "No manual chama-se «$naam».";
  @override
  String timerMerkKies(String keuze) =>
      "Escolha na app: «$keuze».";
  @override
  String get timerMerkStapHalf =>
      "Esta máquina ajusta-se em passos de meia hora.";
  @override
  String get timerMerkStapUur =>
      "Esta máquina ajusta-se em passos de uma hora.";
  @override
  String timerMerkMax(String uren) =>
      "Pode programar com até $uren de antecedência.";
  @override
  String timerMerkMin(String uren) =>
      "O tempo mais curto é $uren.";
  @override
  String get timerMerkBron =>
      "Isto vem do manual ou da página de ajuda da marca. Outro modelo pode funcionar de outra forma. Nesse caso, veja o manual da sua máquina.";
  @override
  String get timerHulpMerkNiet =>
      "A sua marca não está aqui? Cada marca dá-lhe um nome. Veja o manual da sua máquina.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Só quando há alguém em casa";
  @override
  String get thuisAlleenUit =>
      "Pode funcionar com o temporizador quando não está em casa.";
  @override
  String get thuisAlleenAan =>
      "Assim, o aparelho só é planeado quando há alguém em casa. Num dia em que não está, espera até regressar.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: ligue mesmo antes de sair. Sol: ${approxPercent(pct)} (ao voltar a casa ${approxPercent(later)}). Só se for seguro para este aparelho.";
  @override
  String zodraThuis(String name) =>
      "$name: ligue assim que chegar a casa. A cada hora que passa há menos sol.";
  @override
  String get avondMaaktNietUit =>
      "Quando chega a casa, o sol já quase desapareceu. Nessa altura, tanto faz a que horas liga algum aparelho.";
  @override
  String get eerderWegHint =>
      "Sai de casa mais cedo? Então faça a notificação chegar mais cedo.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: hoje não há ninguém em casa durante o dia."
      : "$names: amanhã não há ninguém em casa durante o dia.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Amanhã há alguém em casa e está previsto sol."
      : "${const ['Na segunda-feira', 'Na terça-feira', 'Na quarta-feira', 'Na quinta-feira', 'Na sexta-feira', 'No sábado', 'No domingo'][weekday - 1]} há alguém em casa e está previsto sol.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Em «$tegel» consta que ${const ['à segunda-feira', 'à terça-feira', 'à quarta-feira', 'à quinta-feira', 'à sexta-feira', 'ao sábado', 'ao domingo'][weekday - 1]} há alguém em casa durante o dia.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Está em casa ao fim de semana? Indique-o em «$tegel». Assim planeamos também a máquina de secar nesses dias."
      : "Está em casa ao fim de semana? Indique-o em «$tegel». Assim, nesses dias, planeamos também o que espera que haja alguém em casa.";
  @override
  String get weekendInstellen => "Definir o fim de semana";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "A sua bateria plug-in fica cheia por volta ${_das(tijd)}. O que ligar depois funciona com sol que, de outra forma, iria para a rede.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Escolhido pela app: a sua bateria plug-in ${kw == null ? '' : 'carrega e descarrega até $kw kW e '}dá energia à sua casa quando precisa. Dá sempre a mesma quantidade? Então o momento depois de estar cheia conta ainda mais.";
  @override
  String get accuStekkerGrootteVraag =>
      "Qual é o tamanho da sua bateria plug-in?";
  @override
  String get accuStekkerZonderGrootte =>
      "Sem o tamanho, a app não consegue dizer quando fica cheia. O tamanho está na app ou no manual da sua bateria.";
  @override
  String get accuStekkerHint =>
      "Indique o tamanho e a app diz quando fica cheia.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Calculado sem a sua bateria plug-in. Por isso não aparece aqui nenhum valor. Indique o tamanho em $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Com a sua bateria plug-in conta como poupança o que a sua casa tira a menos da rede em comparação com o mesmo ciclo a uma hora normal (início entre ${_a(van)} e ${_a(tot)}). A app calcula isso de meia em meia hora, com a sua bateria.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Nos dias de sol, o seu sol e as horas baratas costumam apontar para o mesmo momento: por volta do meio-dia. Assim, este plano também o ajuda com um contrato dinâmico.";
  @override
  String voorproefGeld(String money) =>
      "Com a sua tarifa, isso vale ${approx(money)} por ano.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Com a sua tarifa, isso vale ${approx(money)} por ano a partir de $year.";
  @override
  String get voorproefZonderKosten =>
      "Paga custos de injeção? Introduza-os e a app tem-nos em conta.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'Em 4 de cada 5 dias, os seus painéis produziram no máximo ${percent(pct)} a mais ou a menos do que o previsto. É o que mostram ${_n(dagen, 'dia', 'dias')} que introduziu.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Carrega um carro elétrico em casa ou tem um termoacumulador? Gastam muita eletricidade. Então a app também lhe diz as horas mais baratas para eles.'
      : boiler
      ? 'Carrega um carro elétrico em casa ou tem um termoacumulador? Gastam muita eletricidade. Então a app também os planeia com o seu sol.'
      : 'Carrega um carro elétrico em casa? Então a app também lhe diz quando é mais barato carregar.';
  @override
  String get grootTijdschakelaar =>
      'Acerta a hora uma só vez. Essa hora serve para as próximas semanas.';
  @override
  String kanAltijdBij(String group) =>
      'Pode sempre alterar em $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Carro: pode carregar ${_das(from)} ${_as(to)}, a $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'A carregar o seu dia…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Deslize o ecrã para baixo para tentar de novo.";
  @override
  String get verouderdOnlineVervolg =>
      "Não precisa de fazer nada: a nova previsão chega sozinha. Até lá, o plano é menos fiável.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Não é possível ler as suas definições";
  @override
  String get instellingenOnleesbaarTekst =>
      "A app não consegue ler as suas definições agora. Tente de novo. Não resulta? Então configure a app de novo. Também nos pode enviar um relatório.";
  @override
  String get opnieuwInstellen =>
      "Configurar de novo";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'A Córsega ainda não está incluída. Lá, as regras para a eletricidade que injeta na rede são diferentes das da França continental.';
  @override
  String get tariefBandUitleg =>
      'A app calcula a sua poupança com o seu preço das horas baratas acima, não com este preço.';
  @override
  String get tariefBandLeeg =>
      'Preencha acima o seu preço das horas baratas e das horas caras.';
  @override
  String get tariefUurUitleg =>
      'O que paga em média por kWh, com impostos e IVA. Portanto, não só o que acresce ao preço de mercado.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Até $jaar, inclusive, ainda tinha compensação. O que fez nessa altura só conta para os custos de injeção."
      : "Até $jaar, inclusive, ainda tinha compensação. O que fez nessa altura não conta em dinheiro.";
  @override
  String get koopPuntAuto => "Carregar o carro nas horas baratas";
  @override
  String get koopPuntKlein => "Quando a sua eletricidade solar chega para carregar e para pequenos aparelhos";
  @override
  String get proefNietGestartKort => "Teste gratuito ainda não iniciado";
  @override
  String get proefWachtGoedkeuring =>
      "O período de teste gratuito ainda aguarda aprovação. É a conta de uma criança? Então um dos pais tem primeiro de aceitar, no seu próprio dispositivo. Não paga nada por isso.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "O preço de mercado está abaixo de zero ${isToday ? "hoje" : "amanhã"} ${_das(van)} ${_as(tot)}. Mesmo assim, outro momento é mais barato, porque nessas horas os custos de rede são mais altos.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "O preço de mercado está abaixo de zero agora, até ${_as(tot)}. Mesmo assim, outro momento é mais barato, porque nessas horas os custos de rede são mais altos.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "Na Alemanha, o preço de mercado está abaixo de zero ${isToday ? "hoje" : "amanhã"} $uren.";
  @override
  String get deMeestalNl => "Nos Países Baixos, costuma ser assim também.";
  @override
  String get deMeestalBe => "Na Bélgica, costuma ser assim também.";
  @override
  String get deAdviesDynamisch =>
      "Com o seu contrato dinâmico, é melhor não injetar na rede nessa altura. Se for preciso, desligue o inversor na app do inversor. Ligue os aparelhos grandes nessas horas.";
  @override
  String get deAdviesVast =>
      "Com um preço fixo ou compensação, não precisa de fazer nada. Use simplesmente a sua própria energia solar.";
  @override
  String deGoedkoopst(String uren) =>
      "Segundo o preço alemão, as três horas mais baratas são $uren. Costumam ser também as mais baratas para si.";
  @override
  String get deBron =>
      "Com base no preço de mercado alemão, não no seu próprio preço. Fonte: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Fonte: preço de mercado alemão, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "Na Áustria, o preço de mercado também pode ficar abaixo de zero nessa altura.";
  @override
  String get deKanOokCh =>
      "Na Suíça, o preço de mercado também pode ficar abaixo de zero nessa altura.";
  @override
  String get deKanOokCz =>
      "Na Chéquia, o preço de mercado também pode ficar abaixo de zero nessa altura.";
  @override
  String get de51Nieuw =>
      "As instalações mais recentes podem não receber pagamento pela eletricidade injetada nessas horas. Use ou armazene então a sua própria energia solar.";
  @override
  String get de51Mogelijk =>
      "A sua instalação começou a funcionar em 25 de fevereiro de 2025 ou depois? Então pode não receber pagamento pela eletricidade injetada nessas horas. Use ou armazene então a sua própria energia solar.";
  @override
  String get deNieuwVraag =>
      "Instalação ligada em 25 de fevereiro de 2025 ou depois";
  @override
  String get deNieuwUitleg =>
      "Então pode não receber pagamento pela eletricidade injetada nas horas com preço de mercado abaixo de zero.";
  @override
  String de60Voorstel(String watt) =>
      "Sugestão: 60\u00A0% da potência, $watt. As instalações novas sem contador inteligente muitas vezes não podem injetar mais. Altere-o se no seu caso for diferente.";
  @override
  String get deVanaf2027Vraag =>
      "Instalação ligada em 1 de janeiro de 2027 ou depois";
  @override
  String get deVanaf2027Uitleg =>
      "Então muitas vezes só pode injetar até 50\u00A0% da potência, em vez de 60\u00A0%.";
  @override
  String de50Voorstel(String watt) =>
      "Sugestão: 50\u00A0% da potência, $watt. As instalações ligadas a partir de 2027 muitas vezes não podem injetar mais até haver um contador inteligente com caixa de controlo. Altere-o se no seu caso for diferente.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Sugestão: 50\u00A0% da potência, $watt. As instalações de 20\u00A0kWp ou mais ligadas a partir de 2027 muitas vezes não podem injetar mais, mesmo com contador inteligente. Altere-o se no seu caso for diferente.";
  @override
  String get netUrenTitel =>
      "Horas de rede baratas (§ 14a, módulo 3)";
  @override
  String get netUrenUitleg =>
      "Tem com o seu operador de rede uma tarifa de rede variável no tempo para a bomba de calor, o carregador ou a bateria? Escolha o seu operador de rede. Se não estiver na lista, introduza as horas baratas da tabela de preços dele.";
  @override
  String get netUrenOpRekening =>
      'Na sua fatura de eletricidade, procure «Netzbetreiber». Pode ser uma empresa diferente do seu comercializador.';
  @override
  String get netUrenZoek =>
      'Procurar por nome ou local';
  @override
  String get netUrenOmgeving =>
      'Na sua zona';
  @override
  String get netUrenAlle =>
      'Todos os operadores de rede';
  @override
  String netUrenVanafDag(String datum) =>
      "A partir de $datum, a sua tarifa de rede depende da hora. A app planeia então nas horas mais baratas.";
  @override
  String get netUrenZelf =>
      'A app não tem as horas desta empresa. Introduza-as a partir da tabela de preços.';
  @override
  String get netUrenToevoegen =>
      "Adicionar horas";
  @override
  String get netUrenGeen =>
      "Não preenchido";
  @override
  String get deAdviesEigenApp =>
      "Veja a sua própria app de preços; se o preço aí for negativo, é melhor não injetar na rede.";
  @override
  String get gbMeterOpGmt => 'O meu contador fica em GMT o ano todo';
  @override
  String get gbWintertijdUren =>
      "Alguns contadores ficam na hora de inverno (GMT) todo o ano. Então, no verão, as suas horas baratas começam uma hora mais tarde no relógio. Veja na sua fatura ou pergunte ao seu comercializador.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "A sua bateria carrega mais devagar do que o seu sol produz. Por volta ${_das(tijd)}, parte do seu sol já vai para a rede: um bom momento para os seus aparelhos.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Água quente: pouco sol nestas semanas. Deixe a bomba de calor seguir o seu próprio programa.";
  @override
  String get warmtepompBoilerVoet =>
      "A sua bomba de calor tem um programa que de vez em quando aquece mais a água (contra a legionela, uma bactéria)? Deixe-o ligado.";
  @override
  String get boilerBalkonDal =>
      "Termoacumulador: o seu painel de varanda é pequeno demais para o termoacumulador. Deixe-o aquecer nas suas horas baratas.";
  @override
  String get boilerBalkonEenPrijs =>
      "Termoacumulador: o seu painel de varanda é pequeno demais para o termoacumulador. A hora não muda a sua fatura.";
  @override
  String get boilerBalkonNacht =>
      "Termoacumulador: o seu painel de varanda é pequeno demais para o termoacumulador. Deixe-o aquecer durante a noite.";
  @override
  String get uurEenheid => 'h';
  @override
  String get ogMeldingSchatting =>
      "É uma estimativa: a app não sabe quão carregada está a sua bateria. Veja quanto está carregada e indique-o na app ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Sobra hoje: ${approxKwh(kwh)} para aparelhos grandes.'
      : 'Sobra amanhã: ${approxKwh(kwh)} para aparelhos grandes.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Se não puder esperar: atenção à bateria.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Amanhã a hora não importa';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Amanhã a sua bateria quase não recebe sol.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "O seu contrato diz «dinâmico», ou a app do seu comercializador mostra um preço por hora ou por quarto de hora? Escolha então «$contractUur».";
  @override
  String get contractUurWel =>
      "A app obtém todos os dias os preços por hora da sua zona e diz-lhe quando os seus aparelhos funcionam mais barato.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "O relógio do seu telemóvel não está certo. Defina a hora como automática nas definições do telemóvel para que as horas na app fiquem certas.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'A notificação da noite não chegou ${_plural(n, one: 'uma vez', other: '$n vezes')} nos últimos dias. Muitas vezes, o telemóvel suspende a app para poupar bateria.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Funciona quando as notificações estão ligadas ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (relógio da máquina ainda não acertado? Então $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Explicação: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Este número é do seu local anterior e aqui não conta. Quando souber quanto os seus painéis produziram aqui num ano, preencha-o.";
  @override
  String get wegVervangVraag =>
      "Já tem esta viagem planeada. Quer substituí-la pela nova?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Não foi possível preparar o seu plano agora. Não é um problema da sua ligação à internet. Tente novamente.";
  @override
  String get autoNietMorgen =>
      "Carro: amanhã não haverá sol suficiente para carregar. Carregue quando lhe der jeito.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "A sua bateria: amanhã à noite ${approxKwh(kwh)}${ochtend ? ', chega até de manhã' : tot == null ? '' : ', chega até cerca ${_das(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: amanhã à noite com a sua bateria, a partir ${_das(tijd)}";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Amanhã aplica-se o dia todo a sua tarifa mais baixa. A hora não importa.';
  @override
  String get frSeizoenUren =>
      'Em França, as suas horas baratas podem mudar entre o verão e o inverno. Confirme-as na fatura quando a estação muda (1 de abril e 1 de novembro).';
  @override
  String get landVraagPerioden =>
      'A sua fatura mostra um preço por kWh diferente para P1, P2 e P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'hoje $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Tarifa bi-horária";
  @override
  String get tariefTijdvakken => "Tarifa por períodos horários";
  @override
  String get tariefNachtLaag => "Tarifa noturna muito baixa";
  @override
  String get tariefMiddag => "Horas baratas ao meio-dia";
  @override
  String get tariefNetUren => "Tarifa de rede por horário";
  @override
  String get salderenNaam => "compensação";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Resgatar um código';
  @override
  String get huisTeGroot =>
      'Há demasiado para partilhar. Por agora, as pessoas da sua casa não veem os novos ciclos deste telemóvel. Tente novamente mais tarde.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "${_asCap(tijd)} indicou o nível: cerca de $kwh\u00A0kWh. A partir daí a app calcula com esse valor.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "${_asCap(tijd)} a sua bateria ligada indicava cerca de $kwh\u00A0kWh. A partir daí a app calcula com esse valor.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "O melhor momento para os seus aparelhos: com o seu próprio sol ou nas horas baratas."
          : zon
              ? "O melhor momento para os seus aparelhos: com o seu próprio sol."
              : "O melhor momento para os seus aparelhos: nas horas baratas.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag uma lavagem pode ter ${approxKwh(kwhDag)} de sol próprio, ${isToday ? 'hoje' : 'amanhã'} ${approxKwh(kwhNu)}. ${isToday ? 'Hoje' : 'Amanhã'} não há um bom momento de sol para os seus aparelhos; nesse dia, provavelmente sim.";
  @override
  String get regelNaVensterZon =>
      "Já não cabe na parte mais soalheira do dia. Depois, o sol ainda cobre grande parte do ciclo; quanto, está indicado acima.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Quando ligar?";
  @override
  String get inAgendaBestand =>
      "Partilhar como ficheiro de calendário";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Esta comparação é um pouco favorável ao seu próprio contrato: a app pôs estes ciclos precisamente nas horas baratas desse contrato.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'As horas são as de casa.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Os termos ou a política de privacidade mudaram. Estão em $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Partilhar as suas horas baratas (por exemplo, para imprimir)";
  @override
  String get koelkastTitel =>
      "Horas baratas para os próximos 7 dias";
  @override
  String get koelkastVoet =>
      "As horas fixas do seu contrato de eletricidade. Via SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Faltam os preços por hora de hoje. Verifique a ligação à internet e tente de novo.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Escolha primeiro o seu país.";
  @override
  String get adStekkerTelt =>
      "Os painéis plug-in também contam.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Para o tempo da sua zona. Sem morada, sem GPS: basta uma localidade próxima.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Vai ligar um aparelho? Toque em «$timer» ou «$aan». Assim conta aqui.';
  @override
  String get dagenWeerLanger =>
      'Os dias já estão a ficar maiores outra vez.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Este número é dos seus painéis anteriores e agora não conta. Quando souber quanto os painéis atuais produzem num ano, preencha-o.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Os ciclos anteriores também contam com os seus preços atuais. Se os preços mudarem, este valor muda também.";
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
      'Deixe os aparelhos para ${isTomorrow ? 'amanhã' : weekdagLang(weekday)}: '
      'nesse dia há mais sol, aprox.\u00A0$venster '
      '(${onzeker ? 'ainda incerto' : 'estimativa'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Provavelmente não vai haver muito mais sol '
      '${isToday ? 'nos próximos dias' : 'nos dias seguintes'}. Se '
      'não puder esperar, ${isToday ? 'hoje' : 'amanhã'} (aprox.\u00A0'
      '$venster) é a melhor hipótese (em parte com o seu sol).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Aguarde até ${weekdagLang(weekday)}${onzeker ? ' (ainda incerto)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Melhor dia para os seus aparelhos: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Não foi possível guardar. O telemóvel está cheio? Liberte algum espaço e tente de novo.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => '${_das(van)} ${_as(tot)}';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Obrigado. A previsão fica como está.";
  @override
  String get terugbetaaldBewaard => "As suas definições e o seu registo mantêm-se.";
  @override
  String allesWissenBewaar(String knop) =>
      "Não é possível anular. Quer guardar os seus dados? Toque primeiro em «$knop».";
  @override
  String allesWissenHuizen(String namen) =>
      "As suas outras casas também são apagadas: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Este telemóvel também sai da sua família. Os outros mantêm os seus próprios dados.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Quer continuar a receber notificações? Toque aqui ou abra a app. Caso contrário, as notificações param sozinhas.";
  @override
  String get laatsteVoorStilLente =>
      "Depois disso, recebe no máximo mais uma, quando o sol voltar na primavera.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "As baterias estão a ${percent(a)} e a ${percent(b)}.";
  @override
  String get kanaalLopend =>
      "Ciclos em curso";
  @override
  String get kanaalLopendUitleg =>
      "A que horas um aparelho termina, enquanto está a funcionar";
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
    'Definições → Bateria → Arranque de aplicações → SunMoment → desative «Gerir automaticamente» e ative todos os interruptores.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Definições → Aplicações → SunMoment → Utilização da bateria da aplicação → escolha «Sem restrições».',
  ];
  @override
  List<String> get hulpRealme => const [
    'Definições → Bateria → Definições de poupança de energia → Gestão da bateria das aplicações → SunMoment → ative «Permitir atividade em segundo plano».',
  ];
  @override
  List<String> get hulpVivo => const [
    'Mantenha premido o ícone do SunMoment → Informações da aplicação → Bateria → Otimização da bateria → escolha «Não otimizada».',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "O que pode fazer";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Compare o seu preço com uma oferta com horas baratas, com os seus próprios números.";
  @override
  String get eenPrijsTipsUitleg =>
      "Como gastar menos eletricidade, com a fonte.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Apenas um teste: as suas definições ficam como estão.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "A app não consegue ler este ficheiro. Escolha um ficheiro criado pelo SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Domingo: melhor dia da semana para lavar";
  @override
  String get weekKeuzeUitleg =>
      "Uma notificação ao domingo à noite, só quando um dia é claramente mais soalheiro.";
  @override
  String get kanaalOverzicht =>
      "Resumos";
  @override
  String get kanaalOverzichtUitleg =>
      "Ao domingo à noite: o melhor dia da semana para lavar. No dia 1 do mês: o seu mês anterior com energia solar.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Ontem: previsto $verwacht, real $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Ontem a app previa $verwacht. Não sabe quanto os seus painéis produziram de facto.";
  @override
  String get recordSindsBegin =>
      "Provavelmente o dia mais soalheiro desde que começou a usar a app.";
  @override
  String recordSinds(String datum) =>
      "Provavelmente o dia mais soalheiro desde ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Notificação quando o preço está baixo";
  @override
  String get prijsMeldingUitleg =>
      "No máximo uma por dia, só durante o dia.";
  @override
  String get prijsMeldingNegatief =>
      "Preço de mercado abaixo de 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "O seu preço abaixo de $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Indique o seu próprio preço por kWh para escolher também um limite seu.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Preço de mercado abaixo de 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "O que paga nessa altura depende do seu contrato.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Preço baixo: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "O seu preço fica então abaixo de $grens por kWh, já com os seus impostos e a margem do comercializador.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "O seu telemóvel não conseguiu guardar a chave do seu contador agora. Tente de novo daqui a pouco.";
  @override
  String get nietBewaard =>
      "O seu telemóvel não conseguiu guardar isto agora. Tente de novo daqui a pouco.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Hoje a sua bateria quase não recebe sol.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Feito: os painéis estão a produzir $kw\u00A0kW agora.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Verificação: as regras da app ainda estão certas? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Verificação: que marcas para ligar estão desativadas por agora? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Regras onde vive";
  @override
  String get regelsUitleg =>
      "Estas são as regras que se aplicam ao seu local. Em cada uma vê a fonte e quando a verificámos.";
  @override
  String get regelsGeen =>
      "A app não tem regras próprias para o seu local. Calcula com o que indica.";
  @override
  String get regelsVerouderd =>
      "Algumas regras para o seu local não são verificadas há muito tempo. Voltam depois de uma atualização da app.";
  @override
  String get regelBesparing =>
      "O que poupa um kWh do seu próprio sol";
  @override
  String get regelRegeling =>
      "Regime de injeção na rede";
  @override
  String get regelOudeRegeling =>
      "Regime antigo de injeção na rede";
  @override
  String get regelPiek =>
      "Tarifa de rede sobre o seu pico de consumo";
  @override
  String get regelSpitsuren =>
      "Horas de ponta na rede";
  @override
  String get regelStekker =>
      "Painéis plug-in";
  @override
  String get regelFeestdagen =>
      "Feriados com horas baratas";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "A lista deste ano ainda não foi publicada. Até lá, a app conta um feriado como um dia útil normal.";
  @override
  String regelTarief(String naam) =>
      "Tarifa $naam";
  @override
  String regelNagekeken(String datum) =>
      "Verificado a $datum";
  @override
  String get regelStatusGeldt =>
      'Aplica-se agora';
  @override
  String get regelStatusBesloten =>
      'Decidido, ainda não se aplica';
  @override
  String regelVanaf(String datum) =>
      "Válido a partir de $datum";
  @override
  String get regelKloptNiet =>
      "Não está certo?";
  @override
  String regelFeedback(String id) =>
      "A regra $id não está certa.\nO que é diferente?\nConhece a fonte oficial? Coloque aqui a ligação:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Medido pelo seu contador, nas horas sugeridas: $kwh do seu próprio sol.";
  @override
  String get gemetenAlleenOpen =>
      "Medido só enquanto Hoje estava aberto. A estimativa acima conta todas as horas.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Uma semana com pouco sol. Quando chegar um dia de sol, vai vê-lo aqui.";
  @override
  String stekkerMinderDan(int watts) =>
      "Aqui o seu kit tem de fornecer menos de $watts watts no total.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "O seu telemóvel não conseguiu ler a chave do seu contador agora. Tente de novo daqui a pouco: a ligação mantém-se.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Aqui os painéis não podem ser ligados a uma tomada com ficha. Só um eletricista certificado os pode ligar de forma fixa.";
  @override
  String get stekkerRegelsOnbekend =>
      "Não conhecemos as regras para kits solares de varanda no seu país. Quantos watts são permitidos e se pode ligá-lo à tomada por si próprio varia de país para país. Confirme as regras locais antes de o ligar.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "O seu Shelly tem palavra-passe? Então a app não o consegue ler por agora. Mantenha a palavra-passe ativa.";
  @override
  String get koppelStapHuawei =>
      "Peça ao seu instalador para ligar o Modbus TCP no seu dongle ou inversor Huawei. A app só lê.";
  @override
  String get koppelStapSungrow =>
      "Peça ao seu instalador para ligar o Modbus TCP no seu Sungrow WiNet-S, ou use a porta LAN do inversor. Escreva aqui o endereço IP.";
  @override
  String get koppelStapOpenDtu =>
      "Mantenha ligada a leitura sem palavra-passe nas definições de segurança do OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "Ligue o modo local na app AP EasyPower. A app lê pela porta 8050.";
  @override
  String get koppelStapMarstek =>
      "Ligue a Open API na app Marstek. Se não funcionar, pergunte ao suporte da Marstek. Escreva aqui o endereço IP da sua bateria.";
  @override
  String get koppelStapHomey =>
      "Ative a API local nas definições do seu Energy Dongle na app Homey. Aí também aparece o endereço IP. A app só lê um contador sem encriptação, como nos Países Baixos e na Bélgica.";
  @override
  String get koppelStapSparky =>
      "A API local está ativa a partir do firmware 95 (Flint: 105). Pode verificar na app Chargee: Profile → My House → Local API. A app só lê um contador sem encriptação, como nos Países Baixos e na Bélgica.";
  @override
  String get koppelStapSmartGateways =>
      "Ligue o gateway ao seu Wi-Fi como indica o manual da Smart Gateways. Escreva aqui o endereço IP do gateway; encontra-o no seu router. A app lê a porta 82.";
  @override
  String get koppelStapEcoTracker =>
      "Escreva aqui o endereço IP do seu EcoTracker; encontra-o no seu router. Sem ligação? Verifique na app everHome se Lokaler HTTP-Server está ligado.";
  @override
  String get aqKoppelStapAdres =>
      "Escreva aqui o endereço IP deste aparelho; encontra-o no seu router. A app só lê.";
  @override
  String get aqKoppelStapGoEController =>
      "Na app go-e, ligue a API HTTP local v2 do seu Controller. Escreva aqui o endereço IP do Controller. A app só lê a rede e os painéis.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Escreva o endereço IP do seu SmartEVSE. A app lê o contador que no menu se chama EV METER; se estiver em Disabled, não há potência para ler.";
  @override
  String aqKoppelMenu(String pad) =>
      "No menu do fabricante: $pad. Noutra língua, o nome pode ser diferente.";
  @override
  String get koppelStapEvcc =>
      "Escreva aqui o endereço IP do dispositivo onde corre o evcc; encontra-o no seu router. A app lê do evcc a sua bateria doméstica, os seus painéis e o que o seu carregador está a carregar agora, porta 7070. Não controla nada. Se o evcc tiver um contador de rede, a app também lê o que ele mede.";
  @override
  String get koppelStapIammeter =>
      "Ligue o seu IAMMETER ao seu Wi-Fi. Escreva aqui o endereço IP; encontra-o no seu router. A app lê apenas a potência, sem a nuvem da IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "No IoTaWatt, chame Grid à série da sua ligação à rede e Solar à dos seus painéis. Ative «Allow negative values» em Grid, para que a app veja quando injeta na rede. O seu IoTaWatt tem palavra-passe? Então a app ainda não o consegue ler. Mantenha a palavra-passe.";
  @override
  String get koppelStapEchonet =>
      "Escreva aqui o endereço IP do seu controlador HEMS, da sua bateria doméstica ou do seu inversor; encontra-o no seu router. A app pergunta por ECHONET Lite o que os seus painéis, a sua bateria doméstica e o seu contador fazem agora. Não controla nada.";
  @override
  String get koppelStapAmsReader =>
      "Dê ao seu AMS reader um endereço fixo no seu router e escreva aqui esse endereço IP. A app lê a potência diretamente do leitor, sem nuvem. Uma palavra-passe no leitor pode continuar ativa.";
  @override
  String get koppelShellyKanalen =>
      "Somar todos os canais";
  @override
  String get koppelShellyKanalenHulp =>
      "O seu Shelly tem mais do que um canal. Medem juntos a casa toda? Ative esta opção. Algum canal mede só os painéis ou um aparelho? Deixe-a desativada.";
  @override
  String get koppelTekenOm =>
      "Trocar mais e menos";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Uma compra fica associada à sua Conta Apple. Outra pessoa da sua família, com uma conta própria, tem de fazer a sua própria compra.";
  @override
  String get koopAccountGoogle =>
      "Uma compra fica associada à sua Conta Google. Outra pessoa da sua família, com uma conta própria, tem de fazer a sua própria compra.";
  @override
  String get geldTerugIos =>
      "Não gostou? Pode pedir o reembolso à Apple: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Teste gratuito ainda não iniciado · abra o SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Ligar o seu contador ou inversor (teste)';
  @override
  String get koppelProefUitleg =>
      'Novo: a app só lê, na sua própria rede Wi-Fi. Um relatório de teste ajuda-nos.';
  @override
  String get koppelStuurVerslag =>
      'Enviar relatório de teste';
  @override
  String get koppelVerslagVraag =>
      'Funciona. Quer ajudar-nos? Envie o breve relatório de teste. Não contém endereço nem número de série.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (estimado)';
  @override
  String get heleDagUren => 'todo o dia';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "A sua eletricidade é mais barata em horas fixas. Sem a app, uma máquina funciona muitas vezes nessas horas baratas. Por isso não aparece aqui um valor. Introduza em $instellingen → $stroomEnPrijs os preços por kWh das suas horas; assim a app calcula o valor.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Painéis cobertos de neve";
  @override
  String get sneeuwUitleg =>
      "Hoje a app não conta com o sol. A app deixa este dia de fora quando aprende quanto produzem os seus painéis.";
  @override
  String get sneeuwGezet =>
      "Painéis cobertos de neve: hoje a app não conta com o sol.";
  @override
  String get buurDelen => "Conte a um vizinho com painéis";
  @override
  String get buurTekst =>
      "O SunMoment diz-lhe quando ligar a máquina de lavar roupa e a de lavar loiça com a sua própria energia solar.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Agora sobram $kw\u00A0kW.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Na semana passada: ${_plural(n, one: 'uma vez', other: '$n vezes')} com o seu próprio sol.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Contador";
  @override
  String get koppelGroepOmvormer =>
      "Inversor";
  @override
  String get koppelGroepBatterij =>
      "Bateria";
  @override
  String get koppelBatterijViaOmvormer =>
      "A sua bateria está ligada ao inversor (por exemplo BYD)? Então ligue o inversor. Ele também mostra a bateria.";
  @override
  String get koppelIpNakijken =>
      "Verifique também se o endereço IP está certo. Encontra-o no router ou na app do aparelho.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Não responde, embora o seu outro aparelho responda. Está ligado, ou o router deu-lhe outro endereço IP?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Atenção: segundo o próprio relógio, esta medição é ${_das(tijd)}. O aparelho ainda recebe dados, e o relógio dele está certo?";
  @override
  String get koppelPoortDicht =>
      "O aparelho está lá, mas não deixa a app entrar. A ligação provavelmente ainda está desligada.";
  @override
  String get koppelNacht =>
      "Agora está escuro. Alguns inversores dormem e não respondem. Tente outra vez durante o dia.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Para um contador P1 com a nova API (v2). Toque em Testar. Depois carregue no botão do contador P1 quando a app pedir.";
  @override
  String get koppelDrukKnop =>
      "Carregue agora brevemente no botão do seu contador P1. A app está à espera.";
  @override
  String get koppelKnopTeLaat =>
      "O botão não foi carregado. Toque outra vez em Testar.";
  @override
  String get koppelCertFout =>
      "Este aparelho não consegue provar que é um contador HomeWizard verdadeiro. A app não fala com ele.";
  @override
  String get koppelSleutelWeg =>
      "A app já não pode ler o seu contador. Toque em Testar e carregue outra vez no botão.";
  @override
  String get koppelStapKostal =>
      "Peça ao seu instalador para ligar o Modbus/SunSpec (TCP) no seu inversor KOSTAL. Escreva aqui o endereço IP.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Mais sobre a compra";
  @override
  String get liveMinderZon =>
      "Agora os seus painéis produzem menos do que o previsto.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "O seu inversor indica uma avaria. Veja na app dele ou ligue ao seu instalador.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "O que faria uma bateria em casa?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Com uma bateria de $size\u00A0kWh: cerca de ${oneOrRange(low, high)}\u00A0kWh por dia da bateria para a sua casa, nos próximos $n dias.";
  @override
  String get batterijCheckGeen =>
      "Nos próximos dias sobra pouco sol para carregar uma bateria.";
  @override
  String get batterijCheckUitleg =>
      "Uma estimativa com a previsão do tempo e o consumo com que a app conta (90\u00a0% utilizável, 89\u00a0% de rendimento). Não é um conselho de compra, nem diz nada sobre o retorno do investimento.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "A partir dos quilómetros";
  @override
  String get autoKmVeld =>
      "Quilómetros entre dois carregamentos";
  @override
  String get autoVerbruikVeld =>
      "Consumo do seu carro (kWh por 100\u00A0km, aparece no ecrã do carro)";
  @override
  String get autoTweeAutos =>
      "Dois carros num só carregador? Some o que carregam juntos.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Assim é um dia (exemplo)";
  @override
  String get voorbeeldLabel =>
      "Exemplo, não é a sua casa";
  @override
  String voorbeeldDag(String from, String to) =>
      "Um dia de sol. A melhor altura para os seus aparelhos é entre ${_a(from)} e ${_a(to)}.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: ligue ${_as(at)}";
  @override
  String get voorbeeldUitleg =>
      "Assim é o ecrã Hoje. Depois de configurar, a app conta com o seu local, painéis e aparelhos. Os valores só aparecem com os seus próprios dados.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Tomada inteligente (Shelly)";
  @override
  String get stekkerUitleg =>
      "Ligue um aparelho com uma tomada Shelly no seu próprio Wi-Fi. Só quando carrega no botão, nunca sozinha. Não para a máquina de secar. Deixe um aparelho funcionar só quando for seguro. Só funciona com um aparelho que, após um corte de energia, continua sozinho o programa já escolhido. Experimente primeiro.";
  @override
  String stekkerAdres(String name) =>
      "Endereço da tomada para $name";
  @override
  String get stekkerKnop =>
      "Ligar pela tomada";
  @override
  String get stekkerFout =>
      "A tomada não respondeu. Ligue o aparelho à mão.";
  @override
  String get stekkerWachtwoord =>
      "Palavra-passe da tomada (só se definiu uma)";
  @override
  String get stekkerFoutWachtwoord =>
      "A tomada pede uma palavra-passe, ou a palavra-passe está errada. Ligue o aparelho à mão.";
  @override
  String get stekkerFoutGeweigerd =>
      "A tomada recusa-se a ligar: protegeu-se a si própria (potência a mais, sobreaquecimento ou falha de tensão). O aparelho não está ligado.";
  @override
  String stekkerTimer(int minutes) =>
      "A tomada está ligada, mas um temporizador na tomada desliga-a sozinho dentro de $minutes min. Se o seu programa demorar mais, desative esse temporizador na app da Shelly.";
  @override
  String get stekkerFoutHttps =>
      "Esta tomada só comunica de forma segura (HTTPS, como as Shelly novas). A app ainda não consegue fazer isso no iPhone e no iPad. Ligue o aparelho à mão.";
  @override
  String get stekkerFoutAnder =>
      "Neste endereço responde um dispositivo diferente do anterior. Nada foi ligado. Se for a sua tomada nova, introduza o endereço outra vez.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Outro inversor SunSpec";
  @override
  String get koppelStapSma =>
      "Peça ao seu instalador para ligar o Modbus no seu inversor SMA. Depois disso, a app lê sem palavra-passe. Escreva aqui o endereço IP.";
  @override
  String get koppelStapSolarEdge =>
      "Peça ao seu instalador para ligar o Modbus TCP no seu inversor SolarEdge; só funciona com um cabo de rede. Só um dispositivo se pode ligar de cada vez. A app tenta sozinha as portas 1502 e 502.";
  @override
  String get koppelStapSunSpec =>
      "Peça ao instalador para ativar o Modbus TCP (SunSpec). Diga-lhe que a app só lê.";
  @override
  String get koppelStapVictron =>
      "No ecrã do seu Victron GX: Settings → Integrations → Modbus TCP Server → ligado. Escolha só leitura se o puder escolher.";
  @override
  String get koppelStapZendure =>
      "Na app Zendure, adicione HEMS e volte a fechá-lo. Assim liga a API local.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Feito: a bateria está agora a ${percent(pct)}.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "A bateria fica cheia por volta ${_das(tijd)}; ligue os aparelhos depois disso.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Ligar o contador ou o inversor";
  @override
  String get koppelIntro =>
      "Tem um contador inteligente ou um inversor ligado à rede Wi-Fi? Então a app mostra o que está mesmo a produzir agora. Só leitura, só em casa.";
  @override
  String get koppelZoeken =>
      "A procurar contadores que se anunciam na rede Wi-Fi…";
  @override
  String get koppelZoekOpnieuw =>
      "Procurar de novo";
  @override
  String get koppelNietsGevonden =>
      "Nenhum contador se anuncia na rede Wi-Fi. A maioria das marcas não o faz: escolha a sua marca abaixo.";
  @override
  String get koppelKiesMerk =>
      "Ou escolha a sua marca";
  @override
  String get koppelIpAdres =>
      "Endereço IP";
  @override
  String get koppelIpHulp =>
      "Encontra-o na app do router ou no pequeno ecrã do aparelho. É parecido com 192.168.1.23.";
  @override
  String get koppelTest =>
      "Testar";
  @override
  String get koppelBewaar =>
      "Guardar";
  @override
  String get koppelOntkoppel =>
      "Desligar";
  @override
  String koppelLaatstGezien(String tijd) =>
      "visto pela última vez ${_as(tijd)}";
  @override
  String get koppelNogNietGezien =>
      "ainda não visto";
  @override
  String koppelGeluktTerug(String kw) =>
      "Feito: o contador diz que está a injetar $kw\u00A0kW na rede agora.";
  @override
  String get koppelStapHomeAssistant =>
      "No Home Assistant, crie um token de acesso de longa duração no seu perfil → Segurança e cole-o abaixo. Escreva o endereço IP do seu Home Assistant (porta 8123). A app lê a rede, os painéis e a bateria tal como o seu painel de Energia os conhece. De preferência, crie para isso um utilizador à parte sem direitos de administrador.";
  @override
  String get koppelStapYouless =>
      "Escreva o endereço IP do seu YouLess; encontra-o no seu router. A app lê a potência do próprio YouLess, sem nuvem. Tem palavra-passe? Então a app não o consegue ler, porque não inicia sessão. Deixe a palavra-passe ligada.";
  @override
  String get koppelStapEsphome =>
      "Escreva o endereço IP do seu SlimmeLezer ou de outro leitor P1 ESPHome. O servidor web do ESPHome tem de estar ligado; no SlimmeLezer está ligado de origem. A app só lê a potência.";
  @override
  String get koppelStapPowerfox =>
      "Escreva o endereço IP do seu poweropti e, abaixo, o ID do dispositivo que está na etiqueta. A ligação local só funciona com o serviço pago powerfox PRO e o firmware v2.02.07 ou mais recente.";
  @override
  String get koppelStapWattwaechter =>
      "Escreva o endereço IP do seu WattWächter. Ligou a segurança da API? Então cole abaixo o token de leitura de Einstellungen → API-Sicherheit. Se não mostrar potência, desbloqueie primeiro o PIN do seu contador.";
  @override
  String get koppelStapSmaMeter =>
      "Escreva o endereço IP do seu SMA Energy Meter ou Sunny Home Manager. O contador envia sozinho as medições para a sua rede; o seu router tem de deixar passar multicast.";
  @override
  String get koppelStapFritz =>
      "Escreva o endereço IP da sua FRITZ!Box (normalmente 192.168.178.1) e um utilizador da FRITZ!Box com o direito Smart Home; de preferência, crie um à parte. A app só lê o que o seu FRITZ!Smart Energy 250 mede.";
  @override
  String get koppelStapTasmota =>
      "Escreva o endereço IP do seu dispositivo Tasmota. Para uma tomada, deixe Valor vazio. Para um leitor IR no contador, escreva o nome do seu script, por exemplo SML.Power_curr. Se tiver uma palavra-passe web, preencha-a.";
  @override
  String get koppelStapGoodwe =>
      "Ligue o Modbus TCP na app SEMS+; para isso, o inversor tem de estar ligado à internet. Se não resultar, peça ao seu instalador. Escreva aqui o endereço IP do seu inversor. A app só lê.";
  @override
  String get koppelStapAnker =>
      "Na app Anker, ligue o Modbus TCP nas definições para terceiros (Three-Party Control). Escreva aqui o endereço IP da sua Solarbank ou do seu Smart Meter. Funciona com Solarbank Max, XE e 4 E5000 Pro, não com Solarbank 1, 2 ou 3.";
  @override
  String get koppelStapPeblar =>
      "Na página web do seu Peblar, crie um token para a API local nas definições avançadas e cole-o abaixo. Escreva aqui o endereço IP do carregador. Firmware 1.6 ou mais recente.";
  @override
  String get koppelStapGoE =>
      "Na app go-e, ligue a API HTTP local v2. Escreva aqui o endereço IP do seu carregador. A app só lê se o carro está a carregar e a que velocidade.";
  @override
  String get koppelStapNrgkick =>
      "Na app NRGkick, ligue a API local. Escreva aqui o endereço IP. Se definiu um nome de utilizador e uma palavra-passe para a API, preencha-os.";
  @override
  String get koppelStapKebaP30 =>
      "Peça ao seu instalador para ligar a interface UDP com o interruptor DIP DSW1.3 dentro do carregador. Escreva aqui o endereço IP. Não use Modbus ao mesmo tempo.";
  @override
  String get koppelStapKebaP40 =>
      "Na app KEBA eMobility, ligue o Modbus TCP. Escreva aqui o endereço IP do seu carregador. Não use a interface UDP ao mesmo tempo.";
  @override
  String get koppelStapCfos =>
      "Escreva o endereço IP do seu cFos Power Brain. Se a página web tiver palavra-passe, preencha o utilizador e a palavra-passe.";
  @override
  String get koppelStapWarp =>
      "Escreva o endereço IP do seu carregador WARP. A app lê o contador integrado; um WARP sem contador não dá potência.";
  @override
  String get koppelStapSessy =>
      "Escreva o endereço IP do seu Sessy e o nome de utilizador e a palavra-passe impressos no dongle. A app lê a carga e a potência da bateria.";
  @override
  String get koppelStapSessyP1 =>
      "Escreva o endereço IP do seu dongle Sessy P1 e o nome de utilizador e a palavra-passe impressos no dongle. A app lê o que retira da rede e o que injeta nela.";
  @override
  String get koppelStapFenecon =>
      "Escreva o endereço IP do seu FEMS. A interface de leitura vem com o FEMS. Mudou a palavra-passe de convidado? Então preencha a nova abaixo.";
  @override
  String get koppelStapIndevolt =>
      "Na app Indevolt, ligue a interface local (HTTP). Escreva aqui o endereço IP da sua bateria.";
  @override
  String get koppelStapEcoflow =>
      "Ligue o Modbus TCP para o seu EcoFlow STREAM, tal como a EcoFlow descreve. Escreva aqui o endereço IP da unidade principal do seu sistema. A app só lê.";
  @override
  String get koppelStapBluetti =>
      "Ligue o Modbus TCP na página web do seu BLUETTI. Escreva aqui o endereço IP. A app só lê.";
  @override
  String get koppelStapBluettiMeter =>
      "Ligue o Modbus TCP na página web do seu BLUETTI S Meter. Escreva aqui o endereço IP. A app só lê.";
  @override
  String get koppelStapHomevolt =>
      "Peça ao suporte da Tibber para ligar a interface local do seu Homevolt. Depois escreva aqui o endereço IP e a palavra-passe da página web do seu Homevolt.";
  @override
  String get koppelWaaromInstallateur =>
      "Porquê através do seu instalador?";
  @override
  String get koppelWaaromZo =>
      "Porque é que isto é preciso?";
  @override
  String get koppelWaaromSma =>
      "Na SMA, o Modbus vem desligado de fábrica. Só se pode ligar com um acesso de instalador, no mesmo menu das definições de rede, que a SMA protege ainda com o código Grid Guard. Por isso é o seu instalador que o faz. Depois, a app lê sem palavra-passe.";
  @override
  String get koppelWaaromKostal =>
      "O Modbus/SunSpec está nas definições avançadas do seu KOSTAL. Não estão abertas ao proprietário: entrar como instalador pede o código de serviço do instalador. Depois, a app lê sem palavra-passe.";
  @override
  String get koppelWaaromSolarEdge =>
      "O Modbus TCP vem desligado de fábrica. Liga-se no SolarEdge Go, a app para instaladores, no menu de colocação em serviço do inversor. Por isso pede-o ao seu instalador.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "É bom saber: um inversor SolarEdge só aceita uma ligação Modbus de cada vez, e só por cabo de rede. Se uma bateria doméstica, um gestor de energia, o evcc ou outra app já a usa, só um dos dois se pode ligar: a app ou esse sistema. A app diz então que não chega ao inversor. Nesse caso, ligue antes esse sistema (a app também lê o evcc e o Home Assistant) ou um contador à parte, por exemplo P1 ou Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "A porta 502 para Modbus TCP vem desligada de fábrica no WiNet-S, e a Sungrow aconselha a ligar só o necessário. A Sungrow não diz se o proprietário o pode fazer sozinho; o seu instalador pode.";
  @override
  String get koppelWaaromGoodwe =>
      "O Modbus TCP liga-se na app SEMS+. A GoodWe não diz se é possível com uma conta normal de proprietário. Se não conseguir, o seu instalador pode fazê-lo. A app só lê.";
  @override
  String get koppelWaaromKebaP30 =>
      "O interruptor DIP está dentro do carregador. Para lá chegar é preciso abrir a caixa, e por trás há tensão da rede. É trabalho para um eletricista: não abra o carregador por sua conta.";
  @override
  String get koppelWaaromHomevolt =>
      "A interface local do Homevolt vem desligada de fábrica. Só o apoio da Tibber a pode ligar; primeiro verificam se é possível para a sua bateria. Depois, escolhe uma palavra-passe para a página web do seu Homevolt.";
  @override
  String get koppelWaaromPowerfox =>
      "A powerfox só abre a interface local do poweropti com o serviço pago PRO. Sem PRO, a app não consegue ler o seu poweropti, nem com o ID do dispositivo certo.";
  @override
  String get koppelWaaromHomeAssistant =>
      "A app só lê. Com um token de um utilizador à parte sem direitos de administrador, a app não tem mais acesso do que o necessário. Se quiser parar, apague esse token ou esse utilizador no Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Diz à app o que está a injetar na rede ou a tirar dela neste momento.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Diz à app o que os seus painéis produzem neste momento.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Diz à app quanto a sua bateria está carregada.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Diz à app se o seu carro está a carregar.";
  @override
  String get koppelZoekMerk =>
      "Procure a sua marca";
  @override
  String get koppelZoekGeen =>
      "Nenhuma marca encontrada.";
  @override
  String get koppelZoekViaHub =>
      "A sua marca não está na lista? Se usa o evcc ou o Home Assistant, ligue antes esse: leem muitas outras marcas.";
  @override
  String get koppelGHomeWizardVraag =>
      "Tem um contador HomeWizard ou uma Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "A app não consegue ler diretamente os aparelhos HomeWizard. Já lê o seu HomeWizard no seu próprio Home Assistant ou evcc? Então ligue esse: a app lê lá o seu contador.";
  @override
  String get koppelGHomeWizardAndere =>
      "Ou ligue outro leitor P1 que a app conhece:";
  @override
  String get koppelKlaarToken =>
      "Tenha à mão: o endereço IP e um token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Tenha à mão: o endereço IP e a palavra-passe.";
  @override
  String get koppelKlaarLogin =>
      "Tenha à mão: o endereço IP, o nome de utilizador e a palavra-passe.";
  @override
  String get koppelKlaarApparaatId =>
      "Tenha à mão: o endereço IP e o ID do dispositivo da etiqueta.";
  @override
  String get koppelVraagModbusAan =>
      "Pergunte ao seu instalador se o Modbus TCP está ligado.";
  @override
  String get koppelSolarEdgeBezet =>
      "Outro sistema já está a usar a ligação Modbus? O seu SolarEdge só aceita uma de cada vez, e só por cabo de rede.";
  @override
  String get koppelStapKostalKsem =>
      "Na página web do seu KOSTAL Smart Energy Meter, ligue «TCP Slave» para Modbus e guarde as definições. Se não conseguir, peça ao seu instalador. Escreva aqui o endereço IP do seu KSEM. A app só lê. Deixe a encriptação (TLS) do Modbus desligada; a app lê na porta 502.";
  @override
  String get koppelStapNeurio =>
      "Escreva o endereço IP do seu sensor Neurio ou Generac PWRview; encontra-o no seu router. A app lê o sensor na sua própria rede, sem conta.";
  @override
  String get koppelStapSolakon =>
      "O seu Solakon ONE tem de estar na sua rede, com o Modbus TCP ligado. Escreva aqui o endereço IP; encontra-o no seu router. A app só vê a rede elétrica se estiver ligado um contador da Solakon. A app só lê.";
  @override
  String get koppelStapSunEnergyXt =>
      "Na app SunEnergyXT, ligue o modo local da sua bateria. Escreva aqui o endereço IP da sua bateria; encontra-o na app SunEnergyXT. A app só escuta e não envia nada à bateria. Um teste pode demorar até 11 segundos. Enquanto o modo local estiver ligado, a app SunEnergyXT não consegue controlar a bateria e as alterações de estratégia pela nuvem ficam bloqueadas. Desligue de novo o modo local para anular isto.";
  @override
  String get koppelLoginFout =>
      "O dispositivo não aceita a palavra-passe ou o token. Verifique-o, escreva-o de novo e toque em Testar.";
  @override
  String get koppelFritzGeblokkeerd =>
      "A sua FRITZ!Box bloqueia o início de sessão durante algum tempo depois de uma palavra-passe errada. Espere alguns minutos, verifique a palavra-passe e toque em Testar.";
  @override
  String get koppelFritzStrooilicht =>
      "O FRITZ!Smart Energy 250 vê luz parasita. Verifique se está direito e bem preso na porta ótica do contador.";
  @override
  String get koppelFritzGeenWaarden =>
      "O FRITZ!Smart Energy 250 não está a receber valores do seu contador. Está na porta ótica do contador? Tente de novo dentro de um minuto.";
  @override
  String get koppelSolakonMeter =>
      "Contador Solakon ou pinça amperimétrica ligados";
  @override
  String get koppelStekkerVraag =>
      "O que está ligado a esta tomada? A app usa uma tomada só para painéis de varanda, nunca como a sua ligação à rede.";
  @override
  String get koppelStekkerBalkon =>
      "Painéis de varanda";
  @override
  String get koppelStekkerAnders =>
      "Outra coisa";
  @override
  String get koppelSunEnergyXtLokaal =>
      "É bom saber: enquanto o modo local estiver ligado, já não pode controlar a bateria com a app SunEnergyXT. Se voltar a desligar o modo local, volta a poder, mas então esta app já não consegue ler a bateria.";
  @override
  String get koppelStapMennekes =>
      "Peça ao seu instalador para ligar no seu carregador o servidor Modbus TCP para sistemas de gestão de energia. Escreva aqui o endereço IP do seu carregador. Funciona com AMTRON 4You 500 e 4Business 700. A app só lê.";
  @override
  String get koppelWaaromMennekes =>
      "Segundo o guia rápido da MENNEKES, só um eletricista qualificado pode ligar o servidor Modbus TCP no carregador. Por isso, peça-o ao seu instalador.";
  @override
  String get koppelStapSolarAssistant =>
      "A API local do SolarAssistant precisa de uma palavra-passe local: defina-a em «Configuration → Configure local access». Escreva aqui o endereço IP do seu SolarAssistant e cole abaixo um token do seu SolarAssistant. A app só lê.";
  @override
  String get koppelStapSunStrong =>
      "Escreva aqui o endereço IP do seu PVS5 ou PVS6; encontra-o no seu router. Escreva abaixo o número de série do seu PVS; está na app SunStrong Connect ou na etiqueta. É preciso firmware 2025.06 ou mais recente num PVS6, 2025.11 ou mais recente num PVS5. A app só lê.";
  @override
  String get koppelWaaromSunStrong =>
      "A SunStrong tira a palavra-passe da API local do seu PVS do número de série. A app calcula-a sozinha a partir do número de série e nunca a mostra. Só essa palavra-passe fica neste telemóvel, no armazenamento seguro; o número de série não.";
  @override
  String get koppelStapBosch =>
      "Funciona com o K 40 RF (MX400) da Bosch, Buderus e IVT, firmware 15.00.01 ou mais recente. Escreva aqui o endereço IP do gateway; encontra-o no seu router. Escreva abaixo Login e Pass da etiqueta do gateway. Carregue ao mesmo tempo durante 1 segundo nos botões WLAN e Wireless do gateway (as luzes piscam a azul) e toque em Testar no prazo de 5 minutos. A app só lê.";
  @override
  String get koppelWaaromBosch =>
      "A Bosch pede uma única vez Login e Pass da etiqueta e um toque nos botões: assim mostra que tem acesso ao gateway. A app usa a palavra-passe da etiqueta uma única vez para obter um token e não a guarda. Só o token fica neste telemóvel, no armazenamento seguro.";
  @override
  String get koppelKlaarSerienummer =>
      "Tenha à mão: o endereço IP e o número de série do seu PVS.";
  @override
  String get koppelKlaarLabel =>
      "Tenha à mão: o endereço IP e Login e Pass da etiqueta do gateway. Também vai carregar em dois botões do gateway.";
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
      "Carregue agora ao mesmo tempo durante 1 segundo nos botões WLAN e Wireless do seu gateway. A app está à espera.";
  @override
  String get koppelKnoppenTeLaat =>
      "Os botões não foram carregados. Toque outra vez em Testar.";
  @override
  String get koppelCertAnders =>
      "Este aparelho mostra um certificado diferente do da primeira vez. Por isso a app não se liga a ele. Substituiu o aparelho? Desligue-o da app e ligue-o de novo.";
  @override
  String get koppelGroepWarmtepomp =>
      "Bomba de calor";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Diz à app quanto a sua bomba de calor consome agora e a que temperatura está o seu termoacumulador.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Feito: a sua bomba de calor consome agora $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Feito: a água do seu termoacumulador está agora a $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Pela internet, com a sua própria chave";
  @override
  String get koppelGroepCloudUitleg =>
      "Para marcas que a app não consegue ler no seu Wi-Fi, ou quando isso não funciona. A chave é criada por si, na sua conta da marca.";
  @override
  String get koppelWerktViaInternet =>
      "Funciona pela internet: a app lê o servidor da marca, não o aparelho no seu Wi-Fi.";
  @override
  String get koppelStapFoxEss =>
      "Inicie sessão no Fox ESS Cloud. No seu centro pessoal, na gestão de API, gere uma chave API. Escolha abaixo o servidor onde inicia sessão e cole a chave. A app só lê, no máximo uma vez por minuto.";
  @override
  String get koppelStapSenec =>
      "Inicie sessão em developer.senec.com com a sua conta SENEC. Subscreva lá um produto; assim recebe uma chave de subscrição. Cole-a abaixo. A app só lê, no máximo uma vez por minuto.";
  @override
  String get koppelStapVictronVrm =>
      "A ligação ao seu GX no Wi-Fi não funciona, ou não está em casa? Então crie um access token no VRM e cole-o abaixo. A app só lê, no máximo uma vez por minuto.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Os dados vão do servidor da $merk diretamente para este telemóvel, com a sua própria chave. Não há nenhum servidor nosso pelo meio. A chave fica só neste telemóvel, no armazenamento seguro. Quer parar? Desligue aqui, ou apague a chave na sua conta da $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Tenha à mão: uma chave que cria na sua conta da $merk.";
  @override
  String get koppelCloudSleutel =>
      "A sua própria chave";
  @override
  String get koppelKiesInstallatie =>
      "Tem mais de uma instalação no VRM. Escolha abaixo qual a app lê; é testada logo.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "A chave não funciona (ou já não funciona). Crie uma nova na sua conta da $merk, cole-a aqui e toque em Testar.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$nieuw vai substituir $oud. A app lê um aparelho de cada tipo.";
  @override
  String get koppelAdresKloptNiet =>
      "Este endereço não está correto. Parece-se com 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "A sua chave funciona, mas na sua conta da $merk não há nenhum sistema. Crie a chave na conta a que a sua instalação está associada.";
  @override
  String get koppelFoxServerNakijken =>
      "Escolheu acima o servidor em que inicia sessão?";
  @override
  String get koppelViaInternetKort =>
      "pela internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "A chave foi apagada deste telemóvel. Apague-a também na sua conta da $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Desligar?";
  @override
  String get koppelOntkoppelUitleg =>
      "A app deixa de ler e apaga a chave ou a palavra-passe deste telemóvel. Pode voltar a ligar mais tarde.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "A app deixa de ler. Pode voltar a ligar mais tarde.";
  @override
  String get koppelToonSleutel =>
      "Mostrar texto";
  @override
  String get koppelVerbergSleutel =>
      "Ocultar texto";
  @override
  String get koppelOpslaanVraag =>
      "O teste correu bem. Quer guardar este aparelho antes de voltar atrás?";
  @override
  String koppelGekoppeld(String label) =>
      "Ligado: $label. A app mostra agora as suas medições reais.";
  @override
  String get koppelTestBezig =>
      "A testar…";
  @override
  String get koppelNietOpIphone =>
      "Esta marca ainda não funciona no iPhone. A app não a lê aqui.";
  @override
  String get koppelIntroCloud =>
      "Ligue o seu contador, inversor, bateria, carregador do carro ou bomba de calor. Então a app mostra o que está mesmo a produzir e a gastar agora. A app só lê: a maioria das marcas na sua rede Wi-Fi, algumas pela internet com a sua própria chave.";
  @override
  String get koppelProefUitlegCloud =>
      "Novo: a app só lê, na sua rede Wi-Fi ou pela internet com a sua própria chave. Um relatório de teste ajuda-nos.";
  @override
  String get koppelSerienummerKort =>
      "Escreva o número de série completo do seu PVS, como na etiqueta.";
  @override
  String get koppelGekoppeldKort =>
      "ligado";
  @override
  String koppelGeluktWatt(String w) =>
      "Feito: o contador indica agora $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Marcas encontradas: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "O servidor da marca não está a responder agora. Tem internet? Tente outra vez daqui a alguns minutos.";
  @override
  String get onlineApparaatCloud =>
      "O seu aparelho ligado, através do servidor da marca";
  @override
  String get onlineStuurtSleutel =>
      "Enviado: a sua própria chave para essa marca. De volta: as medições do seu aparelho.";
  @override
  String get eigenPrijsTitel =>
      "O seu próprio preço da eletricidade";
  @override
  String get eigenPrijsNiet =>
      "Com a sua própria conta Tibber";
  @override
  String get eigenPrijsUitleg =>
      "Tem um contrato dinâmico com a Tibber? Então inicie sessão com a sua própria conta Tibber. A app planeia depois com o seu próprio preço por quarto de hora, tudo incluído. É uma beta, só nas versões de teste.";
  @override
  String get eigenPrijsWaarom =>
      "Porquê?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Os preços vão da Tibber diretamente para este telemóvel. Não há nenhum servidor nosso pelo meio. A sua sessão fica encriptada neste telemóvel. Quer parar? Toque aqui em Desligar: a app apaga então a sua sessão e os seus preços. Se ativar a cópia de segurança encriptada das chaves dos aparelhos, a sua sessão vai na cópia, encriptada com a sua frase-passe. Para retirar totalmente a sua autorização, faça-o na sua conta Tibber.";
  @override
  String get eigenPrijsInloggen =>
      "Iniciar sessão na Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Depois de iniciar sessão chega a uma página do SunMoment. Copie o endereço dessa página e cole-o aqui.";
  @override
  String get eigenPrijsPlakVeld =>
      "Endereço depois de iniciar sessão";
  @override
  String get eigenPrijsKoppel =>
      "Ligar";
  @override
  String get eigenPrijsGekoppeld =>
      "Ligado. A app planeia com o seu próprio preço.";
  @override
  String get eigenPrijsBron =>
      "Fonte: Tibber (o seu próprio contrato)";
  @override
  String get eigenPrijsOntkoppel =>
      "Desligar";
  @override
  String get eigenPrijsOpnieuw =>
      "Inicie sessão na Tibber outra vez para continuar a usar o seu próprio preço.";
  @override
  String get eigenPrijsFout =>
      "Não foi possível ligar. Inicie sessão outra vez e cole o novo endereço.";
  @override
  String get eigenPrijsKiesHuis =>
      "Que casa?";
  @override
  String get eigenPrijsGeenHuis =>
      "Não há nenhuma casa na sua conta Tibber.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "O seu próprio preço está abaixo de zero ${isToday ? "hoje" : "amanhã"} ${_das(van)} ${_as(tot)}: recebe dinheiro pela eletricidade que usar nessa altura. O que tem de funcionar de qualquer forma: nessa altura.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "O seu próprio preço está abaixo de zero agora, até ${_as(tot)}: recebe dinheiro pela eletricidade que usar. O que tem de funcionar de qualquer forma: agora.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Os seus preços são conhecidos até $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Os seus preços de hoje são conhecidos. Os de amanhã costumam chegar ao longo da tarde.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Os seus preços de hoje e de amanhã são conhecidos.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Ainda não chegaram preços da Tibber. A app volta a tentar mais tarde.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "O seu preço Tibber está em $munt. A app ainda não suporta essa moeda, por isso planeia sem o seu próprio preço.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "O seu preço Tibber está em $munt, mas aqui a app calcula em $hier. Por isso planeia sem o seu próprio preço.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Este não é o endereço depois de iniciar sessão. Copie o endereço da página do SunMoment e cole-o aqui.";
  @override
  String get eigenPrijsGeweigerd =>
      "Não deu autorização à Tibber. Nada foi ligado.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "A Tibber não está acessível agora. Tente novamente daqui a pouco com o mesmo endereço.";
  @override
  String get eigenPrijsPlakken =>
      "Colar";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Desligar?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "A app apaga a sua sessão Tibber e os seus preços neste telemóvel. Depois volta a planear sem o seu próprio preço.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Com os preços de $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Fonte: $bron (em sua casa)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planear com os preços de $bron";
  @override
  String get thuisPrijsVoor =>
      "A app planeia então com estes preços, e não com os preços por hora que ela própria vai buscar.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "A app lê os seus preços da eletricidade na sua própria rede Wi-Fi, diretamente de $bron. Ficam neste telemóvel. A app usa o preço tal como $bron o dá. Os impostos e a margem não estão incluídos? Então também faltam nos valores da app.";
  @override
  String thuisPrijsLezen(String bron) =>
      "A app está a pedir os preços a $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron não dá preços. Defina primeiro aí o seu preço da eletricidade.";
  @override
  String thuisPrijsVast(String bron) =>
      "Em $bron o preço é igual todo o dia. Para o preço, tanto faz quando liga alguma coisa.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron pede uma palavra-passe. Assim a app não consegue ler os preços.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron não está acessível agora. A app só consegue ler os preços em casa, na sua própria rede Wi-Fi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "A app não consegue ler a resposta de $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron dá os preços em $munt. A app não consegue planear com essa moeda.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron dá os preços em $munt, mas aqui a app calcula em $hier. Veja se a moeda em $bron está certa.";
  @override
  String get thuisPrijsDagNiet =>
      "Os preços deste dia ainda não estão neste telemóvel.";
  @override
  String get thuisPrijsOpen =>
      "Abra a app em casa, na sua própria rede Wi-Fi. A app vai então buscá-los.";
  @override
  String get onlineEigenPrijs =>
      "O seu próprio preço da eletricidade, na Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Enviado: o seu próprio início de sessão na Tibber. De volta: os seus próprios preços.";
  @override
  String get onlineViaInternet =>
      "Um aparelho que ligou pela internet, com a sua própria chave, aparece nesta lista.";
  @override
  String get koppelGroepLaadpaal =>
      "Carregador";
  @override
  String koppelGeluktLaden(String kw) =>
      "Feito: o seu carregador está a carregar a $kw\u00A0kW agora.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Fica só neste telemóvel, no armazenamento seguro.";
  @override
  String get koppelApparaatId =>
      "ID do dispositivo";
  @override
  String get koppelWachtwoord =>
      "Palavra-passe";
  @override
  String get koppelWachtwoordAlsAan =>
      "Palavra-passe (só se estiver ativa)";
  @override
  String get koppelGebruiker =>
      "Nome de utilizador";
  @override
  String get koppelMeetwaarde =>
      "Valor";
  @override
  String get koppelMeetwaardeHulp =>
      "Vazio para uma tomada. Para um leitor de contador, por exemplo SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Preencha primeiro a chave ou a palavra-passe.";
  @override
  String koppelGeluktAf(String kw) =>
      "Feito: o contador diz que está a retirar $kw\u00A0kW da rede agora.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Feito: o inversor diz que os painéis estão a produzir $kw\u00A0kW agora.";
  @override
  String get koppelGelukt =>
      "Feito: o aparelho responde.";
  @override
  String get koppelStapHomeWizard =>
      "Ative a API local do contador P1 na app HomeWizard.";
  @override
  String get koppelStapFronius =>
      "Tem um Fronius GEN24? Abra a página web do inversor, vá a Comunicação → Solar API e ative-a. Se não conseguir, pergunte ao instalador.";
  @override
  String get koppelApiUit =>
      "A API local ainda está desligada.";
  @override
  String get koppelNietBereikbaar =>
      "Sem ligação. Está em casa, na sua rede Wi-Fi?";
  @override
  String get koppelToestemming =>
      "A app pode usar a sua rede de casa? Ative Rede local em Definições → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Este aparelho dá uma resposta que a app não conhece. A marca que escolheu está certa? Então envie-nos o relatório de teste abaixo.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Este dispositivo pede uma palavra-passe. A app não inicia sessão, por isso não o consegue ler por agora.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Este dispositivo pede uma palavra-passe ou um token. Escreva-o abaixo e toque de novo em Testar.';
  @override
  String get amKoppelBezet =>
      'O dispositivo responde, mas outras apps estão a lê-lo neste momento. Tente de novo daqui a um minuto.';
  @override
  String get amKoppelMeterPin =>
      'O seu WattWächter ainda não recebe o valor da potência do seu contador. Está na porta ótica do contador? Se continuar sem dar nada, desbloqueie primeiro o PIN do contador.';
  @override
  String get amKoppelEsphomeNamen =>
      'O seu leitor ESPHome não tem sensores com os nomes «Power Consumed» e «Power Produced». A app só lê esses nomes, como o SlimmeLezer os tem.';
  @override
  String get amKoppelLocalNaam =>
      'Não funciona com o nome? Então escreva o endereço IP; encontra-o no seu router.';
  @override
  String get amKoppelShellyGeenEm =>
      'Este Shelly não tem um medidor de energia que a app leia. A app lê um Shelly EM, 3EM, Pro 3EM, Pro EM ou EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'O dispositivo responde, mas neste momento não recebe dados do seu contador. Está bem ligado à porta do contador? Tente de novo daqui a um minuto.';
  @override
  String get amKoppelHaGeenSensoren =>
      'O Home Assistant responde, mas o seu painel de Energia ainda não conhece a rede, os painéis ou a bateria. Configure-os lá e toque de novo em Testar.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'A app não encontra esse valor no seu dispositivo Tasmota. Ele dá: $paden. Escreva um deles em Valor.';
  @override
  String get koppelGeenThuisAdres =>
      "Este não é um endereço da sua rede Wi-Fi. A app não envia nada para lá.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Eletrodomésticos com Home Connect (beta)";
  @override
  String get hcUitleg =>
      "Para Bosch, Siemens, Neff, Gaggenau e Constructa. A app vê quando a sua máquina de lavar roupa, máquina de secar ou máquina de lavar loiça termina.";
  @override
  String get hcWaarom =>
      "Inicia sessão na página da Home Connect, no seu navegador. A app nunca vê a sua palavra-passe. A chave fica neste telemóvel. Só se ativar a cópia de segurança encriptada das chaves dos aparelhos é que ela vai na cópia, encriptada com a sua frase-passe. A app só inicia algo quando toca.";
  @override
  String get hcKoppel =>
      "Ligar a Home Connect";
  @override
  String get hcCodeUitleg =>
      "Inicie sessão na página da Home Connect. Pede um código? Então escreva este código:";
  @override
  String get hcOpenPagina =>
      "Abrir a página";
  @override
  String get hcKopieerCode =>
      "Copiar o código";
  @override
  String get hcWachten =>
      "À espera de que inicie sessão…";
  @override
  String get hcVerlopen =>
      "O código expirou. Tente de novo.";
  @override
  String get hcGeweigerd =>
      "Não deu autorização. Nada foi ligado.";
  @override
  String get hcGekoppeld =>
      "Ligado à Home Connect.";
  @override
  String get hcGeenMachines =>
      "A Home Connect não mostra nenhuma máquina de lavar roupa, de secar ou de lavar loiça.";
  @override
  String get hcKiesMachine =>
      "Que máquina é esta?";
  @override
  String get hcNietGekozen =>
      "Ainda não escolhida. Toque para escolher.";
  @override
  String get hcOntkoppelVraag =>
      "A chave da Home Connect sai deste telemóvel. As suas máquinas não notam nada. A autorização que deu mantém-se na Home Connect até a retirar lá.";
  @override
  String hcKlaarOm(String tijd) =>
      "Termina ${_as(tijd)} (segundo a sua máquina)";
  @override
  String hcStartOm(String tijd) =>
      "Começa ${_as(tijd)} (segundo a sua máquina)";
  @override
  String hcNaAdvies(String duur) =>
      "Isso é $duur mais tarde do que o aconselhado.";
  @override
  String hcVoorAdvies(String duur) =>
      "Isso é $duur antes do conselho.";
  @override
  String get hcZoalsAdvies =>
      "É exatamente o conselho.";
  @override
  String get hcGeenEindtijd =>
      "A sua máquina ainda não tem hora de fim.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Definir hora de fim para ${_a(tijd)}";
  @override
  String hcZetStarttijd(String tijd) =>
      "Definir hora de início para ${_a(tijd)}";
  @override
  String get hcBevestigTitel =>
      "Programar a máquina?";
  @override
  String hcBevestigEind(String tijd) =>
      "A sua máquina inicia mais tarde o programa escolhido e termina ${_as(tijd)}.";
  @override
  String hcBevestigStart(String tijd) =>
      "A sua máquina de lavar loiça inicia o programa escolhido ${_as(tijd)}.";
  @override
  String get hcInstellen =>
      "Programar";
  @override
  String get hcNietVerbonden =>
      "A sua máquina não está ligada à Home Connect agora.";
  @override
  String get hcBedieningUit =>
      "Ative o controlo remoto na máquina.";
  @override
  String get hcStartUit =>
      "Ative o início remoto na máquina. Fica ativo cerca de 24\u00A0horas.";
  @override
  String get hcLokaalBezig =>
      "Alguém está a usar os botões da máquina. Tente daqui a pouco.";
  @override
  String get hcNietKlaar =>
      "A sua máquina não está pronta para começar. Ligue-a e feche a porta.";
  @override
  String get hcGeenProgramma =>
      "Escolha primeiro um programa na máquina.";
  @override
  String get hcGelukt =>
      "Feito. A sua máquina está programada.";
  @override
  String hcFout(String tekst) =>
      "A Home Connect indica: $tekst";
  @override
  String get hcNietBereikbaar =>
      "A Home Connect não está disponível agora. Tente mais tarde.";
  @override
  String get hcOpnieuwKoppelen =>
      "A ligação já não funciona. Ligue a Home Connect de novo.";
  @override
  String get hcVernieuw =>
      "Ler de novo";
  @override
  String get hcStaatWacht =>
      "A sua máquina está agora à espera da hora de início.";
  @override
  String get hcStaatDraait =>
      "A sua máquina está agora a funcionar.";
  @override
  String get hcGeenStarttijd =>
      "A sua máquina ainda não indica hora de início. Verifique na máquina se a hora está definida.";
  @override
  String get hcNietInAccount =>
      "Esta máquina já não está na sua conta Home Connect.";
  @override
  String hcVoegEerstToe(String machines) =>
      "Na Home Connect: $machines. Adicione-os primeiro aos seus aparelhos na app.";
  @override
  String get hcOpslagSlot =>
      "Não é possível ler agora o armazenamento seguro do telemóvel. Desbloqueie o telemóvel e tente novamente.";
  @override
  String get hcOntkoppelTitel =>
      "Desligar?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: a sua máquina de lavar roupa, de secar ou de lavar loiça (só versão de teste)";
  @override
  String get onlineStuurtHomeConnect =>
      "Enviado: a sua chave da Home Connect, e a hora quando a define.";
  @override
  String liveOver(String kw) =>
      "Agora sobram $kw\u00A0kW: bom momento para ligar alguma coisa.";
  @override
  String liveVanNet(String kw) =>
      "Agora está a retirar $kw\u00A0kW da rede.";
  @override
  String livePanelen(String kw) =>
      "Os painéis produzem agora $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "O seu carro está a carregar a $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Os seus carros estão a carregar juntos a $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Esse carregamento vem agora da rede, numa hora cara.";
  @override
  String get liveWachtAlsHetKan =>
      "Agora os seus painéis produzem muito menos do que o previsto. Espere, se puder.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Medido agora: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "A bateria está a ${percent(pct)}.";
  @override
  String get liveBatterijVol =>
      "Bateria cheia: o que ligar agora vem do sol.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Gráficos";
  @override
  String get grafiekStroom =>
      "Eletricidade";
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
      "Preços da eletricidade";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Mais alto é mais caro. Vê os valores quando introduzir o seu próprio preço por kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Abaixo da linha, o preço é inferior a zero.";
  @override
  String get grafiekBatterij =>
      "Bateria";
  @override
  String get grafiekApparaten =>
      "Aparelhos";
  @override
  String get grafiekAuto =>
      "Carregamento do carro";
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
      "Medido enquanto a app estava aberta.";
  @override
  String get grafiekGeenMeting =>
      "Os gráficos medidos aparecem quando ligar um contador, um inversor ou uma bateria.";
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
      "Hora";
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
        ? "Enquanto tiver compensação, a hora não poupa dinheiro."
        : "Enquanto tiver compensação, usar a eletricidade em casa só vale os custos de injeção: ${approx(kosten)} por kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu A partir de $vanaf, usar a eletricidade em casa vale ${approx(later)} por kWh a mais do que injetá-la na rede.";
  }
  @override
  String opDag(int weekday) => const ['na segunda-feira', 'na terça-feira', 'na quarta-feira', 'na quinta-feira', 'na sexta-feira', 'no sábado', 'no domingo'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "O seu telemóvel está a bloquear as notificações do SunMoment.";
  @override
  String get betalingNogVerwerkt => "O seu pagamento ainda está a ser processado. Isto pode demorar um pouco.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Não precisa de pagar outra vez. Mais tarde, toque em «$opnieuwKijken».";
  @override
  String get opnieuwKijken => "Verificar de novo";
  @override
  String get winkelBezig => "A processar, um momento…";
  @override
  String get terugbetaaldTekst => "A versão completa está desligada: a loja já não mostra a sua compra. Isto acontece após um reembolso ou se a loja tiver outra conta iniciada.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Hoje a hora já não importa.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Barato amanhã: $venster.";
  @override
  String get geenWeerbericht => "Sem previsão";
  @override
  String get geenWeerberichtTekst => "Quando voltar a funcionar, verá o seu momento.";
  @override
  String get meldTochThuistijd => "Avisar mesmo assim, na hora de casa";
  @override
  String meldingenTijdThuis(String plaats) => "As notificações chegam na hora de $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "A partir de amanhã, a sua bateria fica apertada. É melhor lavar a roupa hoje." : "A partir de amanhã, a sua bateria fica apertada.";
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
  String get gebruikGoedkopeUren => "Aproveite as horas baratas.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Espere até amanhã." : "Espere até ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Tem de ser hoje? $venster." : "Tem de ser amanhã? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen dias grátis; depois, se quiser, paga uma única vez.";
  @override
  String get kiesEerstPlaats => "Escolha primeiro a sua localidade.";
  @override
  String get kiesPlaatsUitLijst => "Toque na sua localidade na lista.";
  @override
  String get zonVoorbijVandaag => "O sol de hoje acabou.";
  @override
  String get zonnigsteUrenVoorbij => "As horas de mais sol de hoje já passaram.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Falta $days dia grátis', other: 'Faltam $days dias grátis');
  @override
  String get weerKort => "Tempo: serviço meteorológico alemão (DWD)";
  @override
  String get prijsRedenMinstDuur => "O momento mais barato que encaixa.";
  @override
  String get jaMeldHetMe => "Sim, avise-me";
  @override
  String get eenPrijsAnders =>
      "Outro contrato? Altere aqui.";
  @override
  String get alElders => "Já usa o SunMoment noutro sítio?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Menos caro";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Tem esta tarifa: $naam? Mais barato: $uren.";
  @override
  String get landVraagDureUren =>
      "A eletricidade custa-lhe mais a horas fixas?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Amanhã, menos sol.";
  @override
  String get rekenhulpTitel => "Quanto vale a sua própria eletricidade?";
  @override
  String get rekenhulpUitleg => "Indique quanto custa um kWh da rede e quanto recebe por um kWh que injeta. Assim vê quanto vale um kWh do seu próprio telhado.";
  @override
  String get zelfGebruikGeenWinst => "Com o seu tarifário, consumir a própria energia não poupa dinheiro. A hora não importa.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Aqui a sua eletricidade solar rende mais se a injetar na rede. Por isso os seus aparelhos ficam nas horas mais baratas, não ao sol.";
  @override
  String get boilerOpPrijs =>
      "Termoacumulador: deixe-o aquecer nas horas mais baratas, não ao sol. A sua eletricidade solar rende mais se a injetar na rede.";
  @override
  String get zonGelijkPrijsTelt =>
      "Aqui a sua eletricidade solar rende pelo menos o mesmo se a injetar na rede. Por isso os seus aparelhos ficam nas horas mais baratas, não ao sol.";
  @override
  String get boilerOpPrijsGelijk =>
      "Termoacumulador: deixe-o aquecer nas horas mais baratas, não ao sol. A sua eletricidade solar rende pelo menos o mesmo se a injetar na rede.";
  @override
  String get zonAllesVerkocht =>
      "Toda a sua eletricidade solar é vendida. O que gasta em casa vem da rede. A hora não importa para a sua fatura.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Aqui a eletricidade que injeta na rede rende mais do que custa a da rede. Ligue de preferência os seus aparelhos quando o sol não está nos seus painéis, por exemplo depois do pôr do sol${rond == null ? '' : ' (por volta ${_das(rond)})'}.";
  @override
  String get widgetNaZonsondergang => 'De preferência depois do pôr do sol';
  @override
  String autoMorgenZon(String kwh) =>
      "Amanhã o seu telhado dá ao carro cerca de $kwh\u00A0kWh. Esta noite, carregue só o que precisa amanhã de manhã.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "bicicleta elétrica", 'laptop' => "portátil", 'phone' => "telemóvel ou powerbank", 'tools' => "baterias de ferramentas", 'mower' => "robô corta-relva", _ => id };
  @override
  String get kleineApparatenVraag => "O que gosta de carregar com energia solar?";
  @override
  String get kleineApparatenUitleg => "O Hoje diz-lhe então quando os seus painéis dão o suficiente. A potência de cada carregador é uma estimativa.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "${_dasCap(van)} ${_as(tot)} os seus painéis dão o suficiente para: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Kit solar de varanda";
  @override
  String get salderenKlopt => "Está certo";
  @override
  String get salderenAnders => "No meu caso é diferente";
  @override
  String get salderenToch => "Quer mesmo assim usar o seu próprio sol?";
  @override
  String get salderenDagzinAan => "Mostrar o melhor momento";
  @override
  String get huisgenootVraag => "Vive com mais alguém? Ligue quem vive consigo: ambos veem o que já está a funcionar.";
  @override
  String get autoThuisVraag => "Quando está o carro em casa durante o dia?";
  @override
  String get autoAlleenWeekend => "Só ao fim de semana";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Pouco sol hoje. Espere até $dag." : "Pouco sol amanhã. Espere até $dag.";
  @override
  String batterijNietGerekend(String waar) => "Calculado sem bateria doméstica. Tem uma? Adicione-a em $waar.";
  @override
  String salderenZin(String plaats) =>
      "Em $plaats costuma haver compensação: o que injeta é descontado do que consome. A hora muda então pouco na sua fatura.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Quando quer ser avisado?';
  @override
  String get wanneerOchtend => 'De manhã';
  @override
  String get wanneerAvond => 'Na véspera, à noite';
  @override
  String get wanneerMoment => 'Na hora certa';
  @override
  String get wanneerAllebei => 'De manhã e na véspera à noite';
  @override
  String get wanneerMomentUitleg => 'A notificação chega quando o aparelho deve ser ligado.';
  @override
  String get kanaalDag => 'Notificação do dia';
  @override
  String get kanaalDagUitleg => 'O melhor momento para os seus aparelhos';
  @override
  String get stilVraag => 'A app esteve em silêncio durante algum tempo, porque não a abriu. Esteve fora?';
  @override
  String get stilTerug => 'Sim, já voltei';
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
  String get proefVoorbijGrijs => 'O seu período de teste terminou. Hoje não perde nada: há pouco sol.';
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
      'Vai programar mais tarde? Escolha a definição com arranque por volta ${_das(tijd)}.';
  @override
  String laatRondStarten(String tijd) => 'Programe para arrancar por volta ${_das(tijd)}';
  @override
  String get timerWeetNietUitleg =>
      'Não sabe que temporizador tem a sua máquina. A app indica a hora a que deve arrancar.';
  @override
  String regelTimerAanname(String uren) =>
      'A app assume um temporizador que vai no máximo até $uren.';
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
      'Aqui pagam-lhe pela sua eletricidade solar mais do que custa a eletricidade da rede. Usá-la em casa não dá então dinheiro. Por isso a app não mostra um valor.';
  @override
  String get maandBlokken =>
      'Aqui o seu preço depende de quanta eletricidade usa por mês, não da hora.';
  @override
  String get gratisTot24Kwh =>
      'Nestas horas, são grátis no máximo 24\u00A0kWh por dia. Acima disso paga a tarifa mais barata das outras horas. Veja no seu contrato.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Ainda tem compensação até $jaar. Até lá, a hora muda pouco a sua fatura. Depois: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Ainda tem compensação até $jaar. Em «Valor por kWh injetado», indique quanto o seu comercializador paga por kWh pela eletricidade que injeta. Isso conta a partir de $jaar. Não sabe? Deixe o campo vazio.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} gastos";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Dos quais $kwh extra graças à hora";
  @override
  String waaromGebruikt(String kwh) =>
      "Este ciclo gasta $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Se ligar agora, funciona totalmente com sol."
      : pct >= 50
          ? "Se ligar agora, funciona sobretudo com sol."
          : "Se ligar agora, funciona em parte com sol.";
  @override
  String get faqTitel =>
      "Perguntas frequentes";
  @override
  String get faqNietErbij =>
      "A sua pergunta não está aqui? Envie-nos uma mensagem.";
  @override
  String get faqAlleenEngels =>
      "Por agora, estas respostas estão em inglês.";
  @override
  String get aannameThuis =>
      "A app parte do princípio de que há alguém em casa durante o dia.";
  @override
  String kloptNietPad(String a, String b) =>
      "Não é assim? Altere em $a → $b.";
  @override
  String get perWeekAanname =>
      "São números habituais; não foram indicados por si. Não é assim? Toque em «$voorstelAanpassen».";
  @override
  String get perWeekUitleg =>
      "Com estes números, a app escolhe para cada aparelho os dias mais soalheiros da semana. O plano de hoje não muda. Um traço (–) significa: ainda sem número, por isso sem proposta semanal para esse aparelho.";
  @override
  String get tijdAanpassen =>
      "Alterar a hora";
  @override
  String get anderMoment =>
      "Ligado a outra hora";
  @override
  String get anderMomentUitleg =>
      "Escolha a hora. A app conta o sol desse momento.";
  @override
  String dagMeesteZon(String venster) =>
      "Mais sol: $venster.";
  @override
  String get dagPlanKomt =>
      "O plano com horas chega na véspera, em «$morgen».";
  @override
  String get zonKaartWaarom =>
      "Sem painéis, o sol não muda nada na sua fatura. A app não sabe se vai chover.";
  @override
  String get plaatsGeenPostcode =>
      "Não é possível procurar por código postal. Escreva o nome da sua localidade ou de uma maior nas proximidades.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: num telhado plano, inclinados numa estrutura. $dakPlatLiggend: os painéis estão mesmo deitados.";
  @override
  String widgetStart(String tijd) =>
      "início $tijd";
  @override
  String get eenHuisgenoot =>
      "alguém da sua família";
  @override
  String get terugOpDieTelefoon =>
      "Só pode ser anulado nesse telemóvel.";
  @override
  String get zelfInvullen =>
      "Não, preencho eu";
  @override
  String get proefAppleVraagt =>
      "Depois, a Apple pede-lhe que confirme uma compra gratuita. Não paga nada.";
  @override
  String proefStartIosLater(int dagen) =>
      "No iPhone e no iPad, inicia o período de teste com o botão «${proefStartKnop(dagen)}» em $instellingen → $volledigTitel. Nunca é cobrado nada automaticamente.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Escreva-nos em $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Ver a versão completa";
  @override
  String get typJePlaats =>
      "Escreva a sua localidade";
  @override
  String get geenGpsRegel =>
      "A app não pede a sua localização. Basta escrever a sua localidade.";
  @override
  String get huisgenootStart =>
      "Alguém da família já usa o SunMoment? Leia ou cole o código";
  @override
  String get huisgenootStartGeen =>
      "Ligação feita. As definições da sua família ainda não chegaram. Responda aqui às perguntas.";
  @override
  String get huisgenootStartOffline =>
      "Sem internet. Tente de novo mais tarde, ou responda às perguntas por si.";
  @override
  String herinnerMeOm(String tijd) =>
      "Lembrar-me ${_as(tijd)}";
  @override
  String herinneringGezet(String tijd) =>
      "Vai receber uma notificação ${_as(tijd)}.";
  @override
  String get gewoneDagLabel =>
      "Não há previsão do tempo: este é um dia normal desta altura do ano.";
  @override
  String get verwachtingTeOud =>
      "A sua última previsão tem mais de três dias, por isso já não é usada.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Temporizador para $uren · termina por volta ${_das(tijd)}";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Temporizador para $uren · começa por volta ${_das(tijd)}";
  @override
  String get andersMenu =>
      "Outra hora";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Hoje não há notificação, e é normal. Num dia com sol suficiente volta a ter notícias da app."
          : "Hoje não há notificação, e é normal. Volta a ter notícias da app no primeiro dia com sol suficiente. Previsto: $dag.";
  @override
  String get exportWeetJe =>
      "Sabe quanta eletricidade injetou na rede no ano passado? Assim a app calcula com mais precisão.";
  @override
  String get invullen =>
      "Preencher";
  @override
  String get welkomKlein =>
      "Sem conta · algumas perguntas curtas";
  @override
  String get instellingenBewaard =>
      "As suas definições estão guardadas.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Por volta desta hora há muito sol nos seus painéis. Assim este ciclo funciona ${bijnaAlles ? 'quase todo' : 'em grande parte'} com a sua própria eletricidade.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Sinto falta de (ponha um x entre os parênteses):\n[ ] preços por hora no meu país\n[ ] carregar a bateria doméstica a partir da rede\n[ ] outra coisa:\n";
  @override
  String get huisNogEenTelefoon =>
      "Ligar outro telemóvel";
  @override
  String get huisWatGedeeld =>
      "O que é partilhado?";
  @override
  String get huisTelefoonNaam =>
      "Como se chama este telemóvel?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Só a sua família vê este nome. Por exemplo: Ana.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Ligado com: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Ainda por fazer neste telemóvel";
  @override
  String get nieuweTelefoonUitleg =>
      "Algumas coisas não vão no ficheiro. Trate delas aqui.";
  @override
  String get nieuweTelefoonHuis =>
      "Tinha a sua família ligada? Se ainda puder, desligue primeiro o telemóvel antigo. Depois ligue de novo este telemóvel.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Ligar este telemóvel";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "A partir de ${datumKort(eind)} recebe menos pela eletricidade que injeta na rede. É aí que esta app mais o ajuda.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Hoje' : 'Amanhã'} $venster a eletricidade está muito mais cara do que o habitual.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Hoje' : 'Amanhã'} a hora faz pouca diferença.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Entre ${_a(van)} e ${_a(tot)}, injetar na rede custa-lhe dinheiro. Nessa altura, use o máximo que puder.";
  @override
  String get uurWilIk =>
      "Diga-nos que quer isto";
  @override
  String get contractCheckAuto =>
      "O carro não entra na conta. No seu caso, é provavelmente o que faz mais diferença.";
  @override
  String get contractCheckGroot =>
      "A bateria doméstica e a bomba de calor não contam. O resultado só diz respeito à máquina de lavar roupa, à máquina de lavar loiça e à máquina de secar.";
  @override
  String get tariefStaatOp =>
      "Está na sua fatura anual.";
  @override
  String tariefResultaat(String gap) =>
      "Usar a eletricidade em casa vale agora ${approx(gap)} por kWh a mais do que injetá-la na rede.";
  @override
  String get exportPerUur =>
      "Recebo um preço diferente a cada hora pelo que injeto na rede";
  @override
  String get exportPerUurUitleg =>
      "A app calcula então hora a hora com o preço de mercado. Não conhece as taxas nem as margens do seu comercializador: o valor é uma estimativa. Recebe um preço fixo pelo que injeta na rede? Então deixe esta opção desligada.";
  @override
  String get uurTerugGeenBedrag =>
      "Recebe um preço diferente a cada hora pelo que injeta na rede. A app só consegue calcular o valor para hoje, com os preços de hoje e o seu próprio preço por kWh. Por isso vê aqui kWh e não um valor.";
  @override
  String somUurTerug(String gap) =>
      "Recebe um preço diferente a cada hora pelo que injeta na rede. A app compara com um momento normal do dia: o seu próprio preço, em média ao longo do dia, menos o preço de mercado nas horas de sol, conforme o sol que houver nessa altura. Hoje dá $gap por kWh. A app não conhece as taxas do seu comercializador pela injeção na rede.";
  @override
  String get tariefKostenHoe =>
      "Como paga os custos de injeção na rede?";
  @override
  String get tariefKostenPerKwh =>
      "Por kWh";
  @override
  String get tariefKostenVast =>
      "Valor fixo por mês ou por escalão";
  @override
  String get tariefKostenVastUitleg =>
      "Um valor fixo não é contado pela app por ciclo: uma lavagem com sol não o altera. Injetar menos pode, no entanto, colocá-lo num escalão mais baixo.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "O resto (${approxKwh(kwh)}) vem da rede." : "O resto (${approxKwh(kwh)}): ${_das(from)} ${_as(to)}.";
  @override
  String get autoOp1FaseMeer =>
      "Em 1 fase vem mais do seu telhado.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Carro: ${today ? 'hoje' : 'amanhã'} sobra pouco sol. Precisa de carregar mesmo assim? As horas com mais sol são ${_das(from)} ${_as(to)}.";
  @override
  String get ampMinUitleg =>
      "Não consegue baixar a corrente de carga? Escolha então a mesma que acima.";
  @override
  String get autoDeelsNet =>
      "Uma parte vem da rede.";
  @override
  String get autoZelf =>
      "Sim, o meu carregador trata disso sozinho";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Água quente: defina o programa de água quente da bomba de calor para $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Escolhido pela app: num dia com previsão, conta a temperatura. A partir de 18\u00A0°C a app não conta nada, com geada conta a potência toda e, entre os dois, uma parte.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Afinal o carro está em casa? Então ${_das(from)} ${_as(to)}, a $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "A sua bateria: esta noite ${approxKwh(kwh)}${ochtend ? ', chega até de manhã' : tot == null ? '' : ', chega até cerca ${_das(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "A sua bateria fica cheia por volta ${_das(tijd)}. Depois, o seu sol vai para a rede: é o melhor momento para os seus aparelhos.";
  @override
  String get accuVangtAlles =>
      "A sua bateria não enche e absorve tudo. Nesse caso, a hora pouco importa.";
  @override
  String accuNietVol(String kwh) =>
      "A sua bateria não chega a encher: o sol só a carrega com ${approxKwh(kwh)}. O que liga de dia vem diretamente do seu telhado.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "O carro e o termoacumulador ficam primeiro com ${approxKwh(kwh)} de sol. Isso não entra na sua bateria."
          : car
              ? "O carro fica primeiro com ${approxKwh(kwh)} de sol. Isso não entra na sua bateria."
              : "O termoacumulador fica primeiro com ${approxKwh(kwh)} de sol. Isso não entra na sua bateria.";
  @override
  String get omvormerGrens =>
      "O seu inversor fornece no máximo";
  @override
  String get omvormerGrensUitleg =>
      "Vazio = sem limite. A potência está no inversor ou na app dele.";
  @override
  String omvormerVeelMeer(String panels) =>
      "É muito mais do que os seus painéis juntos ($panels). O número está certo? Um erro de digitação conta em todas as previsões.";
  @override
  String omvormerVeelMinder(String panels) =>
      "É muito menos do que os seus painéis juntos ($panels). O número está certo? A app nunca conta com mais num dia de sol.";
  @override
  String get basisVerbruik =>
      "A sua casa gasta sempre cerca de";
  @override
  String leegIsAanname(String v) =>
      "Vazio = $v (escolhido pela app).";
  @override
  String get avondVerbruik =>
      "A sua casa gasta à noite cerca de";
  @override
  String get boilerVermogen =>
      "Potência do seu termoacumulador";
  @override
  String get ogWegVerbruik =>
      "Quando estou fora, por dia";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Entre ${_a(van)} e ${_a(tot)} o seu kit dá ${approx(watt)} a mais do que a casa gasta. Bom momento para: carregar ou um aparelho até $watt.";
  @override
  String get balkonAllesZelf =>
      "O que o seu kit dá hoje, a casa já gasta sozinha (frigorífico, router). Não precisa de planear nada.";
  @override
  String get aannamesTitel =>
      "Com que valores conta a app?";
  @override
  String get aannameEigen =>
      "Escolhido pela app";
  @override
  String get aannameZelf =>
      "Preenchido";
  @override
  String aannameHuis(String thuis, String weg) =>
      "A sua casa sem aparelhos: $thuis quando está alguém em casa, $weg quando não está ninguém e de noite.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Inversor: sem limite preenchido. A app faz as contas com a potência dos seus painéis." : "Inversor: no máximo $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Da eletricidade dos seus painéis, ${percent(pct)} perde-se em cabos, no inversor e na sujidade dos painéis. É o valor padrão do PVGIS (Comissão Europeia).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Termoacumulador: $kw kW, $duur por dia.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Kit solar de varanda: sem potência preenchida. A app faz as contas com $watt. É o limite para kits de varanda, não a potência do seu próprio kit."
          : "Kit solar de varanda: no máximo $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Aqui o seu kit pode fornecer no máximo $watts watts no total.";
  @override
  String get stekkerRegelsVerschilt =>
      "Quantos watts são permitidos e se o pode ligar por si próprio varia de país para país.";
  @override
  String get stekkerRegelsKnop =>
      "Ver as regras onde vive";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Kit solar de varanda: sem potência preenchida. A app faz as contas com $watt${usual ? ', o tamanho habitual' : ''}. Quantos watts são permitidos varia de país para país.";
  @override
  String get aannameBron =>
      "Número com fonte";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Em casa durante o dia: ${overdag == null ? 'varia de dia para dia' : overdag ? 'sim' : 'não'}.${terug == null ? '' : " De volta a casa por volta ${_das(terug)}."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "A app conta uma lavagem da máquina de lavar loiça como cerca de $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "A app conta uma secagem da máquina de secar como cerca de $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "O link não abriu. O endereço está agora na área de transferência.";
  @override
  String get controleTitel =>
      "Como verificar por si";
  @override
  String get controleOpbrengst =>
      "Produção do dia: compare com a app do seu inversor.";
  @override
  String get controleNet =>
      "Menos injeção na rede: veja a leitura do contador.";
  @override
  String get controleBesparing =>
      "Poupança: é uma estimativa. Não se consegue medir.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'O que alterar aqui fica logo guardado.';
  @override
  String get planVerandertVraag =>
      'O seu plano vai mudar. Continuar?';
  @override
  String get doorgaanKnop =>
      'Continuar';
  @override
  String gewijzigd(String wat) =>
      'Alterado: $wat';
  @override
  String get ongedaanGemaakt =>
      'Anulado.';
  @override
  String get paneelMinder =>
      'Menos um painel';
  @override
  String get paneelMeer =>
      'Mais um painel';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: menos uma vez por semana';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: mais uma vez por semana';
  @override
  String get anderDakVraag =>
      'Também outro telhado?';
  @override
  String get anderDakJa =>
      'Sim, outro telhado';
  @override
  String get zelfdePanelen =>
      'Não, os mesmos painéis';
  @override
  String get vorigeInstellingenTerug =>
      'Repor as definições anteriores';
  @override
  String get vorigeInstellingenUitleg =>
      'Volta a ter as definições que tinha antes de as copiar. Pode fazê-lo durante 24 horas.';
  @override
  String get terugzetten =>
      'Repor';
  @override
  String get allesWissen =>
      'Apagar tudo e recomeçar';
  @override
  String get nietAllesGewist =>
      'Não foi possível apagar tudo. Tente de novo.';
  @override
  String get allesWissenUitleg =>
      'As suas definições e a sua poupança neste telemóvel são apagadas. A sua compra mantém-se.';
  @override
  String get wissenKnop =>
      'Apagar';
  @override
  String get nlVoorlichting =>
      'informação ao consumidor (Países Baixos)';
  @override
  String get woordenlijstTitel =>
      'Glossário';
  @override
  String get paarDagenWeg =>
      'Estou fora uns dias…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Compensação (net metering)',
            'A eletricidade que injeta é descontada da que tira da rede.'),
        ('Custos de injeção',
            'O que o seu comercializador cobra pela eletricidade que injeta na rede.'),
        ('Wp e kWp',
            'Watt-pico: o que um painel solar dá num teste normalizado com sol forte (1000\u00A0W/m², 25\u00A0°C). Ao ar livre costuma ser um pouco menos; num dia frio e limpo, por vezes mais. 1 kWp corresponde a 1000 Wp.'),
        ('Inversor',
            'O aparelho que torna a eletricidade dos seus painéis própria para a casa.'),
        ('Tarifa de capacidade',
            'Também paga pelo seu pico de potência num dado momento, não só pelo total de kWh.'),
        ('Contrato dinâmico',
            'O preço da sua eletricidade muda a cada hora ou quarto de hora, com o preço do mercado.'),
        ('Valor por kWh injetado',
            'O que recebe por cada kWh que injeta na rede.'),
        ('Ciclo',
            'Uma vez que um aparelho funciona, por exemplo uma lavagem.'),
        ('O seu próprio sol',
            'Eletricidade dos seus painéis que usa no momento em casa.'),
        ('Preço de mercado',
            'O preço da eletricidade no mercado, sem impostos e sem os custos do seu comercializador.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'O sol voltou';
  @override
  String get meldingenUit => 'As notificações estão desligadas';
  @override
  String get hulpTandwiel =>
      'Aqui, «Definições» são as definições do seu telemóvel (a roda dentada), não as do SunMoment.';
  @override
  String get hulpLaatZien =>
      'Não consegue? Mostre este ecrã a alguém que possa ajudar.';
  @override
  String get hulpAndereTelefoons => 'Outros telemóveis';
  @override
  String get testNietGezien => 'Não a viu?';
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
      "${approxStart(withKwh(kwh))} a mais do seu ${balkon ? 'kit solar de varanda' : 'próprio telhado'} graças a esta hora";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Este ciclo recebe ${approxKwh(kwh)} do seu ${balkon ? 'kit solar de varanda' : 'telhado'}: ${approxPercent(pct)} do que gasta.";
  @override
  String waaromTijdstip(String kwh) =>
      "A diferença, ${approxKwh(kwh)}, é um extra graças à hora. Conta como poupança.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Estes ciclos usam ${approxKwh(kwh)} dos ${withKwh(over)} que sobram.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Previsto ${isToday ? 'hoje' : 'amanhã'}: ${approxKwh(kwh)} do seu kit solar de varanda";
  @override
  String get batterijNietOplost =>
      "O que a sua bateria não resolve: quando está cheia, o resto vai para a rede. Num dia cinzento não enche; aí conta o sol direto. E um ciclo pesado à noite esvazia-a antes da madrugada.";
  @override
  String get batterijNetLaden =>
      "A app ainda não conta com o carregamento a partir da rede.";
  @override
  String get batterijNetLadenStand =>
      "Carrega a partir da rede durante a noite? Então indique de manhã quanto tem, em «$accuStandVraag».";
  @override
  String get accuBruikbaarHulp =>
      "Na app da sua bateria, isto chama-se muitas vezes reserva. Reserva de ${percent(10)}? Escolha ${percent(90)}. A capacidade já é a parte utilizável? Escolha ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Mais sobre a sua bateria";
  @override
  String get onlineThuisnetwerk =>
      "A app lê os seus aparelhos ligados na sua própria rede doméstica, enquanto a app está aberta. Isso não passa pela internet. Por isso não aparece nesta lista.";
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
      "Escolhido pela app: sem sol, a sua casa usa $avondKw\u00A0kW à noite e $nachtKw\u00A0kW de madrugada.${warmtepompKw == null ? '' : " A sua bomba de calor também conta depois do sol: cerca de $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Com a sua bateria doméstica conta como poupança o que a sua casa tira a menos da rede em comparação com o mesmo ciclo a uma hora normal (início entre ${_a(van)} e ${_a(tot)}). A app calcula isso de meia em meia hora, com a sua bateria.";
  @override
  String get geldBatterijOnbekend =>
      "Tem uma bateria doméstica, mas a app não sabe o tamanho. Por isso não há aqui um valor. Indique o tamanho em $instellingen → $grpPlaatsPanelen → $grpDak; assim a app conta com a sua bateria.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Não é preciso";
  @override
  String timerZetVanaf(String tijd) =>
      "Defina o temporizador a partir ${_das(tijd)}.";
  @override
  String nuNietsMelding(String tijd) =>
      "Agora não precisa de fazer nada. ${_asCap(tijd)} recebe uma notificação.";
  @override
  String get landGewijzigdPrijzen =>
      "País alterado. Os seus preços foram apagados.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Esta tradução ainda não foi revista. Viu um erro? Avise-nos.';
  @override
  String get nogNietNagekeken => 'ainda não revista';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Com tudo incluído, paga então em média $prijs por kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Com tudo incluído, recebe então dinheiro: em média $prijs por kWh.";
  @override
  String get autoNaApparaten =>
      "Comece a carregar quando os outros aparelhos tiverem terminado, não ao mesmo tempo.";
  @override
  String get uurprijsGeenBedrag =>
      "Com preços por hora, um kWh vale algo diferente em cada hora. A app ainda não conhece esses preços para a sua zona. Por isso vê kWh e não um valor.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "O seu preço durante o ciclo, com tudo incluído: em média $prijs por kWh. Num momento normal ($van–$tot) nesse dia: em média $gewoon.";
  @override
  String get tipEigenDroger =>
      "Calculado com a sua máquina de secar (veja $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Com painéis, a app planeia com o seu próprio sol: nas horas de sol a sua eletricidade é a mais barata. Nos dias cinzentos, veja na app do seu comercializador.";
  @override
  String get uurGeenLeverancier =>
      "Para as horas baratas, veja na app do seu comercializador.";
  @override
  String get uurKiesZelf =>
      "Escolher eu as horas baratas";
  @override
  String get salderenGestoptTitel =>
      "A compensação acabou";
  @override
  String get salderenGestoptTekst =>
      "A eletricidade solar que usa em casa vale agora mais do que a que injeta. Introduza o novo valor e os custos por kWh injetado, e o valor fica certo.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Dias do seu período de teste em que a app tinha um plano para si: $dagen. Ainda não marcou nenhum ciclo. Por isso não foi contada nenhuma poupança.";
  @override
  String get nooitVanzelf =>
      "Não precisa de fazer nada. Nunca é cobrado nada automaticamente.";
  @override
  String get koopGratisDal =>
      "Continua grátis: as horas baratas de hoje.";
  @override
  String koopVia(String winkel) =>
      "Paga uma única vez, através de $winkel. Não há renovação automática.";
  @override
  String get proefWinkelWeg =>
      "A App Store não está a responder agora. Por isso o teste ainda não pode começar. Verifique se tem internet e se iniciou sessão na App Store.";
  @override
  String get herstelNogNiets =>
      "Ainda não foi encontrada nenhuma compra. Tente novamente daqui a um minuto. Verifique também se iniciou sessão com a conta com que comprou.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Que aparelhos, e que temporizador?";
  @override
  String get toonMijnPlan =>
      "Mostrar o meu plano";
  @override
  String get timerKlaarOverUitleg =>
      "Escolha daqui a quantas horas o programa termina.";
  @override
  String get timerStartOverUitleg =>
      "Escolha daqui a quantas horas o programa começa (início diferido).";
  @override
  String get timerEindtijdUitleg =>
      "Escolha a hora a que o programa termina.";
  @override
  String get timerGeenUitleg =>
      "Ligue a máquina à mão e a app diz-lhe a que horas.";
  @override
  String get timerHulpKnop =>
      "Como vejo isso na minha máquina?";
  @override
  String get timerHulpTitel =>
      "Como defino o temporizador?";
  @override
  List<String> get timerHulpStappen => [
        "Encha a máquina e escolha o programa.",
        "Prima o botão com o pequeno relógio até o número coincidir com o que a app diz.",
        "Prima iniciar. A máquina espera e começa sozinha. Depois toque em «$timerGezet» na app.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Como reconhecer: não pode escolher menos tempo do que a duração do programa. Se escolher 3 horas, termina daqui a 3 horas.";
  @override
  String get timerHerkenStartOver =>
      "Como reconhecer: pode escolher menos tempo do que a duração do programa, por exemplo 1 hora? Então é este tipo. Se escolher 3 horas, começa daqui a 3 horas.";
  @override
  String get timerHulpMerk =>
      "Cada marca dá-lhe um nome: início diferido, fim diferido, hora de fim, fim em. Tem dúvidas? Veja o manual da sua máquina.";
  @override
  String get zoLaten =>
      "Deixar assim";
  @override
  String get geenMeldingen =>
      "Não, sem notificações";
  @override
  String get meldingenLaterAan =>
      "Pode sempre ativá-las em $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Quer uma notificação sobre isto de manhã?";
  @override
  String get plaatsTypHint =>
      "Escreva as primeiras letras";
  @override
  String get plaatsNietGevonden =>
      "A sua aldeia não está na lista? Escolha a localidade maior mais próxima. É suficiente.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: hoje à noite não é preciso fazer nada. Defina o temporizador amanhã de manhã.';
  @override
  String get testMeldingKnop => 'Enviar uma notificação de teste';
  @override
  String testMeldingTitel(String titel) => 'Exemplo: $titel';
  @override
  String get testMeldingUitleg =>
      'Isto é um teste: é assim a sua notificação da manhã.';
  @override
  String get testMeldingGestuurd =>
      'Notificação de teste enviada. Não a vê? Veja em «$hulpMelding».';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Não foi possível enviar a notificação de teste.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Em casa e fora";
  @override
  String get stilleUrenTitel =>
      "Não planear enquanto dorme";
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
      "não enquanto dorme";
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
      "Na Dinamarca a app soma ela própria a tarifa de rede do seu operador para cada hora. Não a introduza aqui.";
  @override
  String get allInNettariefKies =>
      "Na Dinamarca a app soma a tarifa de rede do seu operador para cada hora. Escolha primeiro o seu operador de rede em $instellingen → $stroomEnPrijs. Até lá não vê valores.";
  @override
  String get meldingOplossen =>
      "Resolver";
  @override
  String get batterijVooraf =>
      "O seu telemóvel limita o uso de bateria desta app. Uma notificação pode então chegar tarde ou não chegar. Defina o uso de bateria da app como «Sem restrições».";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Também pode começar o período de teste mais tarde, quando o sol voltar.${zon ? ' Até lá, o momento mais soalheiro de hoje continua grátis.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "No seu período de teste de $dagen dias ainda não foi contado nenhum ciclo nem dica: houve pouco sol.";
  @override
  String proefNietsGeteld(int dagen) =>
      "No seu período de teste de $dagen dias ainda não foi contado nenhum ciclo nem dica.";
  @override
  String get thuisWisselt =>
      "Varia de dia para dia";
  @override
  String get thuisWisseltDagen =>
      "Toque nos dias em que há alguém em casa durante o dia.";
  @override
  String get thuisWisseltMeer =>
      "Pode escolher uma hora para cada dia em $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Prefere que não seja à noite?";
  @override
  String get nieuwTijden =>
      "A app escolhe agora as horas de início com mais precisão. Por isso podem ser diferentes das habituais.";
  @override
  String get nieuwOverdagWeg =>
      "Não há ninguém em casa durante o dia? A app diz agora o que convém fazer antes de sair e o que fazer ao chegar a casa.";
  @override
  String get nieuwAutoZon =>
      "O seu carro recebe agora mais vezes uma hora de carregamento com o seu próprio sol.";
  @override
  String get nieuwLangApparaat =>
      "Uma bomba da piscina, ou outro aparelho que funciona durante horas, recebe agora as horas de mais sol.";
  @override
  String get nieuwTimerStap =>
      "O seu temporizador avança em passos de 2 ou 3 horas? Agora pode indicá-lo nos seus aparelhos. Assim o conselho adapta-se ao temporizador.";
  @override
  String get nieuwKoppelenZon =>
      "Novo: ligue o contador, o inversor ou a bateria em casa, normalmente à sua rede Wi-Fi. Assim a app mostra o que os painéis estão mesmo a produzir agora e o que sobra.";
  @override
  String get nieuwKoppelenAccu =>
      "Novo: ligue o inversor ou a bateria, normalmente à sua rede Wi-Fi. Assim a app mostra quão cheia está mesmo a bateria agora e o que os painéis produzem.";
  @override
  String get nieuwKoppelenMeter =>
      "Novo: ligue o contador inteligente à sua rede Wi-Fi. Assim a app mostra o que a sua casa está a retirar da rede agora. Só leitura, só em casa.";
  @override
  String get nieuwGrafieken =>
      "Novo em «$meerKnop»: $grafiekTitel. Aí vê o que os aparelhos ligados mediram, também por dia.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Novo em «$meerKnop»: $grafiekTitel. Aí vê os preços da eletricidade de hoje, e os de amanhã assim que forem conhecidos.";
  @override
  String get nieuwHuisgenoten =>
      "A família liga-se agora com um convite válido durante 10 minutos. Um telemóvel já ligado aprova o novo. Depois partilham também os aparelhos ligados e o que medem.";
  @override
  String get nieuwSleutels =>
      "Novo: as chaves dos aparelhos podem ir na cópia de segurança, encriptadas com uma frase-passe só sua. Assim não tem de ligar de novo os seus aparelhos num telemóvel novo.";
  @override
  String get nieuwJapan =>
      "Novo no Japão: a app conhece agora os preços da eletricidade da JEPX para a sua zona. O seu preço muda a cada hora? Então escolha «$contractUur».";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Qual é o tamanho da sua bateria doméstica?";
  @override
  String get accuWeetNiet =>
      "Não sei";
  @override
  String get accuZonderGrootte =>
      "Sem o tamanho, a app não estima a noite. O tamanho está na app ou no manual da sua bateria.";
  @override
  String get accuHint =>
      "Indique o tamanho e a app estima a noite.";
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
      "Não sabe? Deixe assim: a app conta então com $v.";
  @override
  String get accuStandVraag =>
      "Quanto tem agora?";
  @override
  String accuStand(int pct, String tijd) =>
      "Nível: ${percent(pct)} (${_as(tijd)}). A app conta a partir daí.";
  @override
  String get accuUitlegTitel =>
      "Como a app estima a sua bateria";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "A app calcula por meia hora.\n\nA sua bateria só carrega com o sol que a sua casa e os aparelhos planeados não usam, e não mais depressa do que indica. Sem sol, dá eletricidade à sua casa: à noite $avondKw\u00A0kW, de madrugada $nachtKw\u00A0kW (escolhido pela app). Do que entra, volta a sair cerca de ${percent(rt)}. Esse número é de um fabricante (Tesla Powerwall 3, ficha técnica 2023); a sua bateria pode ser diferente. Se a app não sabe quanto tem, usa a estimativa de ontem ou, senão: vazia à meia-noite. Tudo é uma estimativa.";
  @override
  String accuTot(String tijd) =>
      "Chega até cerca ${_das(tijd)}.";
  @override
  String get accuTotOchtend =>
      "Chega até de manhã.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: esta noite com a sua bateria, a partir ${_das(tijd)}";
  @override
  String accuAuto(String kwh) =>
      "Estimativa: cerca de $kwh\u00A0kWh da sua bateria. O que o carro leva já não vai para a sua casa à noite.";
  @override
  String accuWhyStartStand(String kwh) =>
      "À meia-noite tinha cerca de $kwh\u00A0kWh: a partir do nível que indicou.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "À meia-noite tinha cerca de $kwh\u00A0kWh: a estimativa de ontem.";
  @override
  String get accuWhyStartLeeg =>
      "Não sabemos quanto tinha: supomos que estava vazia à meia-noite.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "A sua bateria: $kwh\u00A0kWh, ${percent(pct)} utilizável, carga e descarga até $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Hoje o sol carrega-a com cerca de $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Depois do sol, a sua casa usa cerca de $kwh\u00A0kWh (frigorífico, luz).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: cerca de $kwh\u00A0kWh da sua bateria.";
  @override
  String accuOverzicht(String kwh) =>
      "Da sua bateria para os seus aparelhos: cerca de $kwh\u00A0kWh de sol próprio (estimativa).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Hoje fica fora do seu plano e das notificações.';
  @override
  String get alGedaanUitleg =>
      'Não conta como poupança.';
  @override
  String get alGedaan =>
      'Já feito';
  @override
  String get alGedaanNietGeteld =>
      'Já feito. Não conta como poupança.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: hoje não cabe. Não quer nada planeado entre ${_a(van)} e ${_a(tot)}.'
          : '$naam: amanhã não cabe. Não quer nada planeado entre ${_a(van)} e ${_a(tot)}.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: hoje não está ninguém em casa para ligar o aparelho.'
          : '$naam: amanhã não estará ninguém em casa para ligar o aparelho.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: hoje não cabe nas horas baratas durante o dia. Ligue quando lhe der jeito."
          : "$naam: amanhã não cabe nas horas baratas durante o dia. Ligue quando lhe der jeito.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: hoje não há nenhum momento fora das horas caras.'
          : '$naam: amanhã não há nenhum momento fora das horas caras.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Em 3 fases sobra hoje pouco sol: são precisos pelo menos $kw.'
          : 'Em 3 fases sobra amanhã pouco sol: são precisos pelo menos $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Em 1 fase é possível ${_das(van)} ${_as(tot)}, se o carregador ou o carro o permitir.';
  @override
  String widgetKlaar(String tijd) =>
      'fim $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: é o que pode poupar. Quanto poupa no seu caso, vê-o em «$overzichtTitel» após algumas semanas.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'O seu período de teste começou';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'A app já pode ajudar a sério. Por isso, o seu período de teste gratuito de $dagen dias começa hoje. Só queria experimentar? Volte a pôr as definições ($pad) como estavam no prazo de ${_plural(proberen, one: '$proberen dia', other: '$proberen dias')} e este período de teste não conta. Só pode fazê-lo uma vez.';
  @override
  String avondNachtStil(String van, String tot) =>
      'Nada é planeado entre ${_a(van)} e ${_a(tot)}. Por isso, esta notificação não chega: a app não planeia nada à noite.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      'Nada é planeado entre ${_a(van)} e ${_a(tot)}. Esta notificação só chega para uma noite barata fora dessas horas.';
  @override
  String get stilleUrenAuto => 'Não se aplica ao carro: carrega sem barulho.';
  @override
  String get autoBoilerWarmtepompTitel => 'Carro, termoacumulador e bomba de calor';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Hoje a sua bomba de calor usa sozinha a energia do sol (${approx('$kw\u00A0kW')}). Sobra muito pouco para os seus aparelhos.'
          : 'Amanhã a sua bomba de calor usa sozinha a energia do sol (${approx('$kw\u00A0kW')}). Sobra muito pouco para os seus aparelhos.')
      : 'A sua bomba de calor usa ${approx('$kw\u00A0kW')} do sol durante o dia. Os horários têm isso em conta.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Não atualizado: agora está em uso outra casa.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Esta ligação pertence a «$naam». A app só partilha ciclos e definições enquanto essa casa está em uso.";
  @override
  String get huisAlleenZon =>
      "Só contam os ciclos com sol. A sua família também vê «Já feito», só hoje. «Hoje não» fica só para si. Também vê a que horas ligou um aparelho.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Usar as definições do telemóvel $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Usar as definições do telemóvel: $name";
  @override
  String get huisgenootVeranderd =>
      "Alguém da família mudou algo. Usar também?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Definido de outra forma neste telemóvel: $wat. Se usar, isto também é substituído.';
  @override
  String get huisgenootBekijken =>
      "Ver";
  @override
  String get pauzeSamenTitel =>
      "Pausa";
  @override
  String get pauzeSamenUitleg =>
      "Sem notificações durante um tempo. Está fora? Então também sem plano nem widget. Na última noite chega mesmo assim a notificação do dia seguinte.";
  @override
  String get pauzeOokPlan =>
      "Também sem plano nem widget (estou fora)";
  @override
  String get huisToevoegenNog =>
      "Adicionar outra casa";
  @override
  String get jeGegevens =>
      "Telemóvel novo";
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
      "Por exemplo, uma casa de férias. Cada casa tem o seu próprio local, painéis, aparelhos e registo.";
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
      "A nova casa começa com as mesmas definições, sem registo. Depois escolha nas definições ($grpPlaatsPanelen) o local e os painéis dessa casa.";
  @override
  String huisWisselMislukt(String name) =>
      "Não foi possível mudar. Continua em $name. Tente mais tarde.";
  @override
  String huisWisselVraag(String name) =>
      "Mudar para $name? A app recomeça com as definições e o registo dessa casa.";
  @override
  String get huisWisselen =>
      "Mudar";
  @override
  String get huisInGebruik =>
      "Em uso";
  @override
  String get huisHernoemen =>
      "Mudar o nome";
  @override
  String get huisVerwijderen =>
      "Remover casa";
  @override
  String huisVerwijderVraag(String name) =>
      "Remover $name? As definições e o registo dessa casa serão apagados. Não é possível anular.";
  @override
  String huisOpties(String naam) =>
      "Opções para $naam";
  @override
  String get huisAppBreed =>
      "O idioma, as notificações e a sua compra valem para todas as casas. A família fica ligada a uma só casa. Um ficheiro para um telemóvel novo contém todas as casas.";
  @override
  String batterijAvond(String kwh) =>
      "Estimativa: depois do sol, a sua bateria fornece cerca de $kwh\u00A0kWh para a noite.";
  @override
  String get batterijWhyTitel =>
      "Como estimamos a sua bateria";
  @override
  String get batterijWhyRendement =>
      "Do sol que entra, sai cerca de 89\u00A0%: uma parte perde-se ao carregar, outra ao descarregar. Esse valor é de um fabricante (Tesla Powerwall 3, ficha técnica de 2023). A sua bateria pode ser diferente.";
  @override
  String get batterijWhyOnzeker =>
      "É uma estimativa: o sol, o seu consumo real e o nível da bateria podem ser diferentes.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Bomba da piscina";
  @override
  String get ogGeneratorKnop =>
      "Gerador";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Vou pôr o gerador a funcionar $duur ($kw kW).";
  @override
  String get ogGeneratorUren =>
      "Quanto tempo?";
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
      "Meça a tensão quando a bateria estiver há 6 horas sem carregar nem fornecer corrente. Por exemplo, de manhã cedo, antes de o sol chegar aos painéis, com o máximo possível desligado. Com consumo, a bateria parece mais vazia do que está. A tabela é da Trojan, para baterias de chumbo-ácido abertas a 25\u00A0°C. Para AGM ou gel é uma estimativa.";
  @override
  String get inAgenda =>
      "Adicionar ao calendário";
  @override
  String agendaTitel(String apparaat) =>
      "Ligar: $apparaat";
  @override
  String get agendaMislukt =>
      "Não foi encontrado nenhum calendário neste telemóvel.";
  @override
  String get csvKnop =>
      "Registo como folha de cálculo (CSV)";
  @override
  String get fooiUitleg =>
      "Uma gorjeta ajuda a pagar os servidores do tempo, dos preços da eletricidade e da partilha com quem vive consigo, e os custos do próprio desenvolvimento, como o GitHub. Assim o SunMoment continua sem publicidade e sem conta, e gratuito para quem não pode pagar. Uma gorjeta é voluntária: não recebe nada em troca.";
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
      "Mais do que uma? Escolha a quantidade no ecrã de pagamento do Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "O seu próprio preço por kWh";
  @override
  String get allInUitleg =>
      "Com preços por hora paga mais do que o preço de mercado. Escreva o que se soma por kWh, como aparece na sua fatura ou no contrato: impostos e taxas, e a margem do seu comercializador, ambos sem IVA. Assim vê quanto custa cada ciclo, em cêntimos. Sem estes números só vê barato e caro. Esvazie os campos para apagar o seu preço.";
  @override
  String get allInBelasting =>
      "Impostos e taxas por kWh (sem IVA)";
  @override
  String get allInOpslag =>
      "Margem do comercializador por kWh (sem IVA)";
  @override
  String get allInBtw =>
      "IVA";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Exemplo: com um preço de mercado de $beurs por kWh paga $prijs por kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag com o seu preço";
  @override
  String get vergelijkFormule =>
      "Calcular a média com o seu preço";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Média das $uren horas que a app conhece; cada hora conta o mesmo. A sua fatura anual é mais exata: conta quando usou realmente a eletricidade.";
  @override
  String get voorproefTitel =>
      "Injeção na rede por ano";
  @override
  String get voorproefVeld =>
      "kWh injetados no ano passado (da sua fatura anual)";
  @override
  String voorproefTekst(String kwh) =>
      "Injeta ${approxKwh(kwh)} na rede por ano.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Com ${_plural(n, one: 'um ciclo', other: '$n ciclos')} por semana com o seu sol, injeta na rede ${approxKwh(kwh)} a menos por ano. É uma estimativa.";
  @override
  String get voorproefStaffels =>
      "Alguns comercializadores cobram custos de injeção por escalões: acima de certa quantidade de kWh paga um valor mais alto. O seu próprio comercializador pode dizer-lhe como funciona no seu caso.";
  @override
  String balkonTitel(int watt) =>
      "Quanto dariam $watt W na minha varanda?";
  @override
  String get balkonUitleg =>
      "Só um teste: as suas definições não mudam. A app calcula com painéis solares normais de 430\u00A0Wp cada. Escolha abaixo a potência do seu kit.";
  @override
  String get balkonRechtop =>
      "Na vertical (no gradeamento da varanda)";
  @override
  String get balkonSchuin =>
      "Inclinado (no chão ou num telhado plano)";
  @override
  String balkonJaar(String kwh) =>
      "Num ano normal, ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Hoje, com o tempo atual: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "É isto que os painéis produzem. Só poupa no que a casa usa nesse momento; o resto vai muitas vezes para a rede sem compensação.";
  @override
  String get balkonNietOpgeslagen =>
      "É uma estimativa em kWh. Nada foi guardado. A app calcula com uma varanda sem sombra. Se houver sombra, será menos.";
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
      "Por exemplo, em casa à segunda e no trabalho à quarta. A máquina de secar e os aparelhos sem temporizador esperam então até estar alguém em casa.";
  @override
  String get weekroosterThuis =>
      "Em casa";
  @override
  String get weekroosterWegWisselt =>
      "Fora, a hora varia";
  @override
  String weekroosterWegTot(String tijd) =>
      "Fora, em casa a partir ${_das(tijd)}";
  @override
  String get weekroosterGelijk =>
      "Igual todos os dias";
  @override
  String get huisInstellingenOvernemen =>
      "Usar as definições da família";
  @override
  String get huisInstellingenVraag =>
      "Usar as definições da sua família?";
  @override
  String get huisInstellingenUitleg =>
      "O seu local, telhado, aparelhos, temporizadores, contrato e preços, operador de rede e carro passam a ser os do outro telemóvel. As suas notificações, o idioma, «$grpThuisWeg», a compra e a ligação continuam seus.";
  @override
  String get huisInstellingenKnop =>
      "Usar";
  @override
  String get huisInstellingenKlaar =>
      "Definições copiadas";
  @override
  String get huisInstellingenFout =>
      "Não resultou. Tente mais tarde.";
  @override
  String get huisInstellingenDelen =>
      "A sua família recebe também o seu local, telhado, aparelhos, temporizadores, contrato, preços e carro, encriptados, para os poder usar. Isso nunca acontece automaticamente. Vê também o nome deste telemóvel.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Partilhar as minhas definições com quem vive comigo";
  @override
  String wegVanTot(String van, String tot) =>
      "Fora de $van a $tot, inclusive";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Está fora até $tot, inclusive. Até lá, sem plano e sem notificações.${offGrid ? " A app só acompanha a bateria." : ""}";
  @override
  String get wegTerug =>
      "Já voltei";
  @override
  String get wegWidget =>
      "Está fora";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Amanhã está fora";
  @override
  String get dakPlatLiggend =>
      'Deitado na horizontal (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Telhado plano com este e oeste? Divida em duas partes';
  @override
  String get warmtepompVraag =>
      'Bomba de calor para aquecimento';
  @override
  String warmtepompKw(String kw) =>
      'De dia no inverno: ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Uma estimativa. No inverno, uma bomba de calor também gasta eletricidade durante o dia. Essa eletricidade vai primeiro para a bomba de calor, por isso sobra menos sol para os seus aparelhos. Nos dias mais amenos a app conta menos, nos dias quentes nada. Talvez a app da sua bomba de calor mostre quanto gasta durante o dia. Não conte aqui a água quente. A app pergunta por ela no termoacumulador.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Horas baratas esta noite: $venster';
  @override
  String get avondmeldingNacht =>
      'Notificação da noite: noite mais barata';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "O que a app envia";
  @override
  String get privacyKopWeer =>
      "Tempo";
  @override
  String get privacyKopHuisgenoten =>
      "Família";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Sem conta. A app não nos envia nada que possamos ler.",
        "Só recebemos as mensagens de feedback que nos enviar.",
        "Todas as suas definições ficam no telemóvel, exceto se ligar a sua família. Com um contrato dinâmico, o telemóvel também descarrega da Bunny.net o ficheiro de preços da sua zona de preço.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "É o próprio telemóvel que pede a previsão (dados de serviços meteorológicos como o alemão DWD). Como em qualquer pedido na Internet, a fonte meteorológica vê o seu endereço IP.",
        "A sua previsão é feita para o seu próprio local. O telemóvel descarrega uma região grande dos nossos ficheiros meteorológicos na Bunny.net e escolhe ele próprio o seu local. Assim ninguém sabe onde mora. Como em qualquer pedido na Internet, a Bunny.net vê o seu endereço IP, mas não o seu local nem as suas definições.",
        "A Bright Sky é só uma reserva: se os nossos próprios ficheiros meteorológicos falharem, um telemóvel Android pede o tempo à Bright Sky. A Bright Sky recebe então a sua localização, arredondada a uma zona de cerca de 10 km. Não no iPhone nem no iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Só se ligar a sua família.",
        "Então a sua lista de que aparelho ligou e quando, e as definições da sua casa (localidade, telhado, aparelhos, contrato), passam encriptadas pelo nosso pequeno script na Bunny.net. Segue também a indicação do aparelho que marcou hoje como «Já feito». Isso nunca conta como poupança.",
        "Não conseguimos ler nada disto. Alguém da família só adota as suas definições com um botão, nunca automaticamente.",
      ];
  @override
  String get privacyAllesLezen =>
      "Ler tudo";
  @override
  String get beloftesKop =>
      "Promessas que pode verificar";
  @override
  String get belofteAccount =>
      "Sem conta";
  @override
  String get belofteAccountCheck =>
      "Não cria nenhuma conta connosco nem inicia sessão connosco.";
  @override
  String get belofteTracking =>
      "Sem rastreio";
  @override
  String belofteTrackingCheck(String online) =>
      "Em «$online» vê os últimos pedidos da app e para onde foram.";
  @override
  String get belofteData =>
      "Os seus dados são seus";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: todos os seus dados num só ficheiro.";
  @override
  String get belofteSom =>
      "Cada poupança tem a sua conta";
  @override
  String get belofteSomCheck =>
      "Toque no (i) ao lado de uma poupança.";
  @override
  String get belofteOnafhankelijk =>
      "Independente";
  @override
  String get belofteOnafhankelijkCheck =>
      "Sem acordos com comercializadores de energia. Sem publicidade, sem subscrição.";
  @override
  String get helpVerbeterenTitel =>
      "Ajude a melhorar o SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Envie alguns números, que pode ver antes";
  @override
  String get helpVerbeterenUitleg =>
      "O SunMoment não tem software de rastreio. Quer ajudar? Então envie estes números. Pode vê-los abaixo, tal como vão no e-mail. Nada é enviado automaticamente: o e-mail é enviado por si e, antes disso, pode apagar o que quiser.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'aprox.\u00A0';
  @override
  String percent(Object n) => '$n\u00A0%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Tudo é gratuito para si";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Não tem painéis solares e paga o mesmo preço todo o dia. Então não há nada a desbloquear: tudo na app continua gratuito. Se juntar painéis, horas baratas ou preços por hora, pode iniciar aqui o período de teste gratuito de $dagen dias quando quiser."
      : "Não tem painéis solares e paga o mesmo preço todo o dia. Então não há nada a desbloquear: tudo na app continua gratuito. Se juntar painéis, horas baratas ou preços por hora, o período de teste gratuito de $dagen dias começa nessa altura.";
  @override
  String get koopMens =>
      "A sua compra paga as previsões do tempo e mantém a app sem publicidade e sem conta SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "Paga o mesmo preço todo o dia. Um contrato com horas baratas poupava-lhe dinheiro? Introduza os preços de uma oferta que encontrou.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "O seu preço agora: $prijs por kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Preço nas horas baratas, tudo incluído";
  @override
  String get vergelijkDuur =>
      "Preço nas horas caras, tudo incluído";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Introduza primeiro o seu preço por kWh. Depois a app pode comparar.";
  @override
  String get vergelijkEenAltijd =>
      "Com estes preços, o seu preço é sempre mais barato.";
  @override
  String get vergelijkUrenAltijd =>
      "Com estes preços, um contrato com horas baratas é sempre mais barato. Até o preço nas horas caras é mais baixo do que o seu preço.";
  @override
  String vergelijkDrempel(int procent) =>
      "As horas baratas só poupam dinheiro se usar mais de ${percent(procent)} da sua eletricidade nas horas baratas.";
  @override
  String get vergelijkUurUitleg =>
      "Tem um contrato com preços por hora. Compare o que pagou em média com um preço fixo.";
  @override
  String get vergelijkGemiddeld =>
      "Pago em média por kWh, tudo incluído (da sua fatura)";
  @override
  String get vergelijkVast =>
      "Preço fixo para comparar, tudo incluído";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Com preços por hora pagou cerca de $verschil a menos por kWh do que com este preço fixo.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Este preço fixo é cerca de $verschil por kWh mais baixo do que pagou com preços por hora.";
  @override
  String get vergelijkGelijk =>
      "Com estes preços custa mais ou menos o mesmo.";
  @override
  String get vergelijkZonderPrijzen =>
      "Preencha os dois preços acima e a app compara.";
  @override
  String get vergelijkGrens =>
      "Aqui só conta o preço por kWh. Custos fixos mensais e descontos não estão incluídos; compare-os por si. A app não nomeia comercializadores.";
  @override
  String get prijzenVeranderdTitel =>
      "Os seus preços mudaram?";
  @override
  String get prijzenVeranderdTekst =>
      "Os preços podem mudar, por exemplo num novo ano ou com um novo contrato. Veja a sua última fatura. Com os preços certos, os valores na app estão certos.";
  @override
  String get prijzenNakijken =>
      "Verificar preços";
  @override
  String get prijzenKloppen =>
      "Ainda certos";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Regras e valores do seu país verificados pela última vez a ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Eletricidade e preço';
  @override
  String get zonnepanelenGeen =>
      'Painéis solares: nenhum';
  @override
  String get geenAuto =>
      'Sem carro';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Carro: $phases fase, $amps A', other: 'Carro: $phases fases, $amps A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 carros';
  @override
  String get kwhPerBeurtVraag =>
      'Quanta eletricidade gasta um ciclo?';
  @override
  String kwhStandaard(String v) =>
      'Não sabe? Deixe em $v.';
  @override
  String get drogerSoortVraag =>
      'Que tipo de máquina de secar tem?';
  @override
  String get drogerCondens =>
      'Máquina de secar de condensação ou de evacuação';
  @override
  String get drogerWarmtepomp =>
      'Máquina de secar com bomba de calor';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Uma máquina de secar com bomba de calor gasta muito menos eletricidade. Contamos com cerca de $kwh por ciclo. É uma estimativa: se souber o valor exato, altere-o abaixo.';
  @override
  String get stilleUrenUitleg =>
      'A app não planeia nenhum ciclo nestas horas, mesmo que a eletricidade seja então mais barata. Útil se tiver vizinhos.';
  @override
  String get stilleUrenVan =>
      'Das';
  @override
  String get wakkerUrenTitel =>
      'A que horas não dorme?';
  @override
  String get stilleUren2Titel =>
      'Também uma pausa durante o dia';
  @override
  String get stilleUrenTot =>
      'Até às';
  @override
  String get resetTitel =>
      'Uma definição foi reposta';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Ao iniciar, a app não conseguiu ler uma definição. Voltou a ficar como no início. Veja nas Definições se está tudo certo.' : 'Ao iniciar, a app não conseguiu ler uma definição em «$groep». Voltou a ficar como no início. Veja aí nas Definições se está tudo certo.';
  // r4-c
  @override
  String get crashKaartTitel => 'Algo correu mal';
  @override
  String get crashKaartTekst =>
      'Quer enviar um relatório? Antes, pode ver o que contém. Nada é enviado automaticamente.';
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
  String get alGedaanTeltNiet => 'Já feito, sem sol. Não conta como poupança.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: hoje não ou já feito';
  @override
  String drogerMorgen(String tijd) => 'Amanhã ${_as(tijd)} a máquina de secar já cabe no sol.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'No inverno: ao domingo à noite, o melhor dia da semana para lavar a roupa, se houver. E num dia de sol, uma notificação de manhã.';
  @override
  String get meldingAvondSub =>
      'Na véspera de um dia de sol, à noite: o que deixar preparado para amanhã.';
  @override
  String meldingGemist(int n) =>
      'A notificação da manhã não chegou ${_plural(n, one: 'uma vez', other: '$n vezes')} nos últimos dias. Muitas vezes, o telemóvel suspende a app para poupar bateria.';
  @override
  String get balkUitlegKnop => 'O que significam as barras?';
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
      'Vai estender a roupa lá fora? O sol e o calor ajudam. A app não sabe se vai chover.';
  @override
  String somInJaar(int jaar, String som) => 'Em $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Os seus dados num só ficheiro';
  @override
  String get verhuisUitleg =>
      'Junte as definições e o registo num só ficheiro. Envie-o para si, por exemplo por e-mail ou para a sua nuvem. Depois abra-o aqui no telemóvel novo. O ficheiro é também uma cópia legível dos seus dados.\n\nO ficheiro tem a sua localidade: não o partilhe com outras pessoas. A chave da sua família não está lá: ligue de novo o telemóvel novo. Recupera a sua compra com «$herstelKnop» em $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Criar e partilhar ficheiro';
  @override
  String get verhuisOpenen =>
      'Abrir ficheiro';
  @override
  String get verhuisVervangVraag =>
      'Transferir os dados?';
  @override
  String get verhuisOverzetten =>
      'Transferir';
  @override
  String get verhuisKlaar =>
      'Pronto: os seus dados estão agora neste telemóvel.';
  @override
  String get verhuisFoutGeenBestand =>
      'Este não é um ficheiro do SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Este ficheiro vem de uma versão mais recente do SunMoment. Atualize primeiro a app.';
  @override
  String get verhuisFoutKapot =>
      'Este ficheiro está danificado. Escolha outro ficheiro do SunMoment, por exemplo uma cópia de segurança mais antiga, ou crie um ficheiro novo.';
  @override
  String get verhuisGeenDeelscherm =>
      'A partilha não funciona neste telemóvel.';
  @override
  String get verhuisHuizenOntbreken =>
      "Atenção: só a casa em uso está neste ficheiro.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: os meus dados';
  @override
  String get verhuisNotitie =>
      'As suas definições e o seu registo do SunMoment. Abra o SunMoment no telemóvel novo e toque em «$alElders → $verhuisStart» no primeiro ecrã. Ou mais tarde: $instellingen → $grpApp → $jeGegevens. Contém a sua localidade: não o partilhe com outras pessoas.';
  @override
  String get verhuisStart =>
      'Telemóvel novo ou cópia de segurança? Recupere os seus dados';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Sombra no painel da varanda?'
      : 'Sombra no telhado?';
  @override
  String get schaduwUitleg =>
      'Há uma árvore ou uma casa à frente do sol? Escolha até que horas ou a partir de que horas os painéis ficam à sombra. Nessas horas a app só conta a luz do céu, não o sol direto. A sombra muda com as estações, por isso é uma estimativa.';
  @override
  String get schaduwTot =>
      'Sombra até cerca das';
  @override
  String get schaduwVanaf =>
      'Sombra desde cerca das';
  @override
  String get schaduwGeen =>
      'Nenhuma';
  @override
  String ampSpoken(int amps) => _plural(amps, one: '$amps ampere', other: '$amps amperes');
  @override
  String kwhSpoken(int kwh) => _plural(kwh, one: '$kwh quilowatt-hora', other: '$kwh quilowatts-hora');
  @override
  String get autoKlaarVraag =>
      'A que horas tem de estar o carro carregado?';
  @override
  String get autoKwhVraag =>
      'Quanto carrega normalmente?';
  @override
  String get autoKwhUitleg =>
      'Aproximadamente quantos kWh uma carga habitual acrescenta à bateria. Muitos carros e carregadores mostram isto depois de carregar. Se não souber, a app indica todo o período barato.';
  @override
  String get autoKwhWeetNiet =>
      'Não sei';
  @override
  String get autoKwhAnders =>
      "Outra quantidade";
  @override
  String get autoZelfZetten =>
      'A app não começa a carregar sozinha. Defina esta hora na app do carro ou no carregador.';
  @override
  String get autoTijdMaaktNietUit =>
      "Carro: os preços quase não mudam de hora para hora. A hora (quase) não muda a sua fatura.";
  @override
  String get autoPrijzenNogNiet =>
      "Carro: os preços por hora até à hora em que o carro tem de estar carregado ainda não saíram. Costumam sair ao longo da tarde ou da noite.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'As definições e o registo deste telemóvel serão substituídos pelos do ficheiro.'
      : 'As definições e o registo deste telemóvel serão substituídos pelos do ficheiro de ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'As pessoas da sua casa vão notar: os ciclos deste telemóvel são substituídos.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Só a casa $naam é substituída. As suas outras casas ficam como estão.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "As outras casas do ficheiro não são adicionadas: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "As outras casas do ficheiro são adicionadas: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Carro: carregue ${_das(from)} ${_as(to)}. É quando a eletricidade é mais barata.'
          : 'Carro: carregue ${_das(from)} ${_as(to)} ($kwh\u00A0kWh). É quando a eletricidade é mais barata.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Carro: até ${_as(to)} a eletricidade é igualmente barata a qualquer hora. Carregue quando lhe der jeito.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Carro: carregue ${_das(from)} ${_as(to)} ($kwh\u00A0kWh). As horas baratas por si só não chegam para isso.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Carro: até ${_as(to)} não há tempo suficiente para $kwh\u00A0kWh. Carregue ${_das(from)} ${_as(to)}.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Nesse tempo cabem cerca de $fits\u00A0kWh. Quer mais? Em $waar, ponha mais tarde a hora a que o carro tem de estar carregado.';
  // top10-c
  @override
  String get feedbackZin =>
      'Esta frase está errada';
  @override
  String get feedbackZinUitleg =>
      'Há uma frase na app que está errada ou soa estranha? Copie-a abaixo e escreva como ficaria melhor. Enviamos também o seu idioma e os nomes dos últimos ecrãs; vê-os abaixo.';
  @override
  String get feedbackZinSjabloon =>
      'A frase na app:\n\nFica melhor assim:\n';
  @override
  String get maandDelenTip =>
      'Partilhar como imagem';
  @override
  String get deelPlaatjeUitleg =>
      'Esta é a imagem que partilha. Não mostra nome nem localidade.';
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
      'A partir de ${weekdagLang(weekday)} a sua bateria fica apertada.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'A partir de ${weekdagLang(weekday)} a sua bateria fica apertada. Melhor dia antes disso: ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Um kWh custa então $at; num momento normal, $normal. Não é mais barato, por isso a app não conta aqui nenhuma poupança.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Inverno: pouco sol';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'O seu kit solar de varanda recebe pouco sol até cerca de ${maandNaam(maand)}. Num dia de sol, continua a ver aqui o melhor momento.'
      : 'Os seus painéis recebem pouco sol até cerca de ${maandNaam(maand)}. Num dia de sol, continua a ver aqui o melhor momento.';
  @override
  String netTip(String van, String tot) =>
      "Bom para a rede: entre ${_a(van)} e ${_a(tot)}, gaste o mínimo de eletricidade que puder. Luzes, televisão e portátil não são problema.";
  @override
  String get netTipBron =>
      'Fonte: Governo dos Países Baixos (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Abre no navegador';
  @override
  String get nieuwTitel =>
      'Novidades';
  @override
  String get nieuwTekst =>
      "Agora pode ligar o contador, o inversor ou a bateria em casa, normalmente à sua própria rede Wi-Fi. Assim vê o que está mesmo a acontecer agora, também em gráficos em «$meerKnop».";
  @override
  String get onlineTitel =>
      'O que fez a app na internet?';
  @override
  String get onlineUitleg =>
      'As últimas 50 vezes que a app obteve ou enviou algo pela internet. Esta lista fica no seu telemóvel. Aparece «Falhou»? É normal se esteve um pouco sem internet. A app tenta de novo mais tarde. Bunny.net e Bright Sky são os servidores onde a app obtém o tempo e os preços. Não estão nesta lista: compras, gorjetas e avaliações. O telemóvel trata disso sozinho com o Google Play ou a App Store.';
  @override
  String get onlineLeeg =>
      'Ainda nada.';
  @override
  String get onlineWissen =>
      "Limpar a lista";
  @override
  String get onlineVaakGelezen =>
      "O que a app lê na internet a cada minuto, como um aparelho pela internet, aparece aqui só nas últimas 10 vezes.";
  @override
  String get onlineWeerBestanden =>
      'Tempo (ficheiros meteorológicos próprios, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Tempo (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Preços da eletricidade (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Tarifa de rede (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Enviado: uma área grande à volta da sua localidade (mais ou menos do tamanho de um país). Não onde mora.';
  @override
  String get onlineStuurtPlaats =>
      'Enviado: a sua localidade, arredondada a cerca de 10\u00A0km, e a data';
  @override
  String get onlineStuurtZone =>
      'Enviado: a sua zona de preços e a data';
  @override
  String get onlineStuurtNetbedrijf =>
      'Enviado: o seu operador de rede';
  @override
  String get onlineStuurtNiets =>
      'Enviado: nada sobre si';
  @override
  String get onlineStuurtHuis =>
      'Enviado: um código aleatório da sua casa e outro deste telemóvel (não o seu número de telefone), e um número de controlo. O resto vai encriptado.';
  @override
  String get onlineGelukt =>
      'Concluído';
  @override
  String get onlineNietNieuw =>
      'Concluído, nada de novo';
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
      'Quanto paga por cada kWh que injeta na rede? Se não pagar nada, deixe vazio.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'É mais do que o seu preço da eletricidade. Queria dizer $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Enquanto tiver compensação, cada kWh que usa poupa-lhe os custos de injeção: cerca de $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Enquanto tiver compensação, escolher a hora poupa pouco. Paga custos de injeção? Indique-os em «O seu preço da eletricidade».';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Com a sua tarifa, cada kWh que usa poupa agora $now (custos de injeção), e a partir de $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Com o seu tarifário: comprar eletricidade custa $prijs por kWh, injetar na rede rende $terug e custa $kosten. Cada kWh que usa poupa, portanto, $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Enquanto tiver compensação, o que injeta é descontado do que consome. Mas os custos de injeção pagam-se sobre tudo o que injeta. Cada kWh que usa poupa, portanto, $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Custos de injeção: o valor que indicou, da sua fatura anual ou tabela de preços.';
  @override
  String get waarom =>
      'Porquê?';
  @override
  String get waaromMoment =>
      'Porquê este momento?';
  @override
  String waaromVan(String naam) =>
      '$naam: porquê este momento?';
  @override
  String get zoRekenenWe =>
      'Como calculamos';
  @override
  String get bronnenKop =>
      'Fontes';
  @override
  String get weerBronHint => 'Mostra a fonte da meteorologia';
  @override
  String get alleBronnen =>
      'Todas as fontes';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Num momento normal (início entre ${_a(van)} e ${_a(tot)}) é, em média, ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'A app compara horas de início de meia em meia hora e escolhe o início em que o sol cobre melhor os ciclos.';
  @override
  String get regelNaWas =>
      'A máquina de secar só arranca quando a máquina de lavar termina.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Já não cabe na parte mais soalheira do dia. Depois, o sol ainda cobre ${approxPercent(pct)}; a partir de ${percent(min)} a app planeia-o na mesma.';
  @override
  String get regelNaElkaar =>
      'Dois aparelhos nunca aquecem ao mesmo tempo: o seguinte começa depois de o anterior aquecer.';
  @override
  String regelTimerPast(String uren) =>
      'O seu temporizador chega no máximo a $uren à frente; este momento está dentro desse limite.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'O seu temporizador chega no máximo a $uren à frente. Por isso, programe-o a partir ${_das(tijd)}.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Disse que de dia há alguém em casa.'
      : 'Disse que de dia não há ninguém em casa. Então o temporizador inicia o ciclo, e a máquina de secar só funciona com alguém em casa.';
  @override
  String regelThuiskomst(String tijd) =>
      'Chega a casa por volta ${_das(tijd)}: o ciclo acaba mesmo nessa altura.';
  @override
  String get regelOffGrid =>
      'Fora da rede: a app só planeia o que a sua bateria e o inversor aguentam.';
  @override
  String waaromSchatting(String tijd) =>
      'Estimativa a partir da previsão do tempo ${_das(tijd)}. Quanto mais longe, menos certa.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'No melhor momento, os seus painéis só dão ${approxKwh(kwh)} a mais de sol próprio do que num momento normal. Abaixo de $grens\u00A0kWh a app não indica hora.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag uma lavagem pode ter ${approxKwh(kwhDag)} de sol próprio, ${isToday ? 'hoje' : 'amanhã'} ${approxKwh(kwhNu)}. A app só diz «deixe» quando um dia seguinte dá pelo menos $grens\u00A0kWh a mais.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Com o seu tarifário: comprar eletricidade custa $prijs por kWh, injetar na rede rende $terug. Cada kWh que usa poupa, portanto, $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Não introduziu o seu tarifário. A app usa a estimativa para o seu país: um kWh que usa poupa $bereik. Usamos o valor mais baixo: $laag.';
  @override
  String get bronSchatting =>
      'Estimativa para o seu país: pesquisa própria da SunMoment sobre preços da eletricidade e remuneração da energia injetada (outubro–novembro de 2026).';
  @override
  String get somNietGeteld =>
      'Não contado: o resto do seu consumo, nem o que faz uma bateria doméstica.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Só contam os ciclos marcados com «$aan» ou «$timer».';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n ciclo: no total ${approxKwh(kwh)} de sol próprio a mais.', other: '$n ciclos: no total ${approxKwh(kwh)} de sol próprio a mais.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Momento normal ($van–$tot): em média $prijs por kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'O seu hábito ($uren): em média $prijs por kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam no momento previsto: em média $prijs por kWh.';
  @override
  String get somPrijzenEigen =>
      'Preços: os que introduziu.';
  @override
  String somPrijzenVast(String bron) =>
      'Preços: os preços fixos destas horas ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Hoje" : "Amanhã"} ${_das(van)} ${_as(tot)} o preço pode ficar abaixo de zero. É uma estimativa, por isso não é certo. O que tem de funcionar de qualquer forma: nessa altura.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "O preço pode estar abaixo de zero agora, até ${_as(tot)}. É uma estimativa, por isso não é certo. O que tem de funcionar de qualquer forma: agora.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Entre ${_a(van)} e ${_a(tot)} o preço pode ficar abaixo de zero: injetar na rede pode então custar-lhe dinheiro. Nessa altura, use o máximo que puder.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Preço estimado durante o ciclo: em média $prijs por kWh, provavelmente entre $lo e $hi. Num momento normal ($van–$tot) nesse dia: em média $gewoon. Uma estimativa, não o preço de mercado.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Preço de mercado durante o ciclo: em média $prijs por kWh. Num momento normal ($van–$tot) nesse dia: em média $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Com a tarifa de rede do seu operador, sem impostos nem a margem do comercializador.'
      : 'Sem impostos, tarifas de rede nem a margem do comercializador.';
  @override
  String regelWakker(String van, String tot) =>
      'O que liga à mão, e a máquina de secar, a app só planeia entre ${_a(van)} e ${_a(tot)}.';
  @override
  String get regelGoedkoopst =>
      'A app escolhe o momento mais barato ainda possível.';
  @override
  String get somGoedkoopBeurt =>
      'Em cada ciclo olhamos para a diferença de preço: o preço de comparação menos o preço nesse momento. Essa diferença vezes os kWh do ciclo é a sua poupança. Contamos com os seus preços do momento em que o marcou.';
  @override
  String get somTip =>
      'Por dica: os kWh da fonte × o seu preço.';
  @override
  String somMetUren(String som) =>
      'Com as suas horas baratas: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Com um só preço: $som';
  @override
  String somOpZon(String som) =>
      'Com sol próprio: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Horas baratas e dicas: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Sol: ${approxKwh(zon)}. Consumo fixo: ${approxKwh(vast)}. Ciclos previstos: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Bateria: ${approxKwh(begin)} no início do dia, ${approxKwh(eind)} no fim.';
  @override
  String ogSomKrap(String reserve) =>
      'Apertado significa: a bateria chega ao fim do dia abaixo de ${approxKwh(reserve)}, ou esgota-se. É quanto a própria app guarda como reserva.';
  @override
  String get taalLandWijzig => 'Alterar';
  @override
  String get beveiligingMail =>
      'Problema de segurança? Envie-nos um e-mail.';
  @override
  String get meldingAanzetten => 'Ativar';
  @override
  String get urenOntbreken =>
      'Escolha ainda que horas são mais baratas. Até lá, a app conta com um só preço.';
  @override
  String urenVerlopen(String naam) =>
      'A app não tem a certeza de que as suas horas ($naam) ainda estão certas. Atualize a app ou introduza as suas horas baratas. Até lá, a app conta com um só preço.';
  @override
  String get urenKiezen =>
      'Escolher as horas mais baratas';
  @override
  String get uurprijzenNogNiet =>
      "Os preços por hora deste dia ainda não chegaram. Os de amanhã costumam chegar ao longo da tarde ou da noite.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Não há ligação, por isso os preços por hora deste dia não chegaram.";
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
      ? 'O seu operador de rede fica no leste da Dinamarca (DK2) e a sua localidade no oeste (DK1). A app usa os preços do seu operador de rede.'
      : 'O seu operador de rede fica no oeste da Dinamarca (DK1) e a sua localidade no leste (DK2). A app usa os preços do seu operador de rede.';
  @override
  String get teWeinigZonKort =>
      'Os seus painéis não produzem o suficiente para os seus aparelhos.';
  @override
  String get huisOnder16 =>
      'Tem menos de 16 anos? Pergunte primeiro à sua mãe ou ao seu pai.';
  @override
  String get huisQrUitleg =>
      'Estão lado a lado? Leia este código com o outro telemóvel: Tenho um código, depois Ler o código.';
  @override
  String get huisQrLabel =>
      'Código como código QR. Leia-o com o outro telemóvel';
  @override
  String get huisScan =>
      'Ler o código';
  @override
  String get huisScanUitleg =>
      'Aponte a câmara para o código QR do outro telemóvel.';
  @override
  String get huisGeenCamera =>
      'A câmara não funciona aqui. Cole ou escreva o código.';
  @override
  String get kwhWatIs =>
      'O que é um kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'O kWh é uma quantidade de eletricidade. A app conta uma lavagem como cerca de $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Quanto mais longa a barra, mais sol nesse dia.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      '${isToday ? 'Hoje' : 'Amanhã'} os seus painéis não produzem o suficiente para os seus aparelhos. Ligue-os quando lhe for mais conveniente.';
  @override
  String get zonVergelijk =>
      clockTexts('Comparado com um momento normal entre as 07:00 e as 22:00: só conta como poupança a energia extra do seu próprio sol.');
  @override
  String get checkMeldingKlaar => 'A próxima notificação está agendada';
  @override
  String get checkMeldingGeen =>
      'De momento, nenhuma notificação agendada. É normal se não vier aí um bom momento, ou se não for um dos seus dias de notificação.';
  @override
  String get checkGeplandGeenPanelen =>
      'Nenhuma notificação da manhã agendada. É normal se hoje já não houver um momento barato, ou se hoje não for um dos seus dias de notificação.';
  @override
  String proefStartKort(int dagen) =>
      'O período de teste começa quando toca no botão e dura $dagen dias.';
  @override
  String get plaatsVraag =>
      'Onde mora?';
  @override
  String get apparatenVraag =>
      'Que aparelhos usa?';
  @override
  String get meldingGoedkoop =>
      'Enviar-me uma notificação sobre as horas baratas';
  @override
  String get ogOpHetNet =>
      'Ligado à rede';
  @override
  String get koopGeeftJe =>
      'Compre uma vez e tem:';
  @override
  String get netbedrijfGeen =>
      'Nenhum operador de rede com este nome.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Comparado com o seu hábito: o preço médio das $uren desse dia.';
  @override
  String planScheeltGewoonte(String money) =>
      'Comparado com o seu hábito, este plano poupa-lhe cerca de $money';
  @override
  String get netbedrijfVraag =>
      'O seu operador de rede';
  @override
  String get netbedrijfHint =>
      'O nome está na sua fatura.';
  @override
  String get netbedrijfZoek =>
      'Pesquisar';
  @override
  String get netbedrijfNietGeladen =>
      'Não foi possível carregar a lista. Verifique a ligação à internet e tente novamente.';
  @override
  String get contractCheckTitel =>
      'O seu contrato serve-lhe?';
  @override
  String get contractCheckKanNiet =>
      'O seu contrato serve-lhe? Para este contrato, a app ainda não consegue calcular isso.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Ciclos no mês passado: $beurten. Com as suas horas baratas custaram ${approx(eigen)}, com um só preço ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Ciclos desde $sinds: $beurten. Com as suas horas baratas custaram ${approx(eigen)}, com um só preço ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Ciclos no mês passado: $beurten de $nodig. A verificação do contrato aparece a partir de $nodig ciclos.';
  @override
  String get contractCheckPast =>
      'Para estes aparelhos, o seu contrato serve-lhe.';
  @override
  String get contractCheckNiet =>
      'Para estes aparelhos, um só preço teria sido mais barato.';
  @override
  String get contractCheckScope =>
      'Só para a máquina de lavar roupa, a máquina de lavar loiça e a máquina de secar. O resto da sua eletricidade não conta.';
  @override
  String get prijsEenVergelijk =>
      'Um só preço todo o dia (para comparar)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Notificação quando fica barato';
  @override
  String get nuGoedkoopUitleg =>
      'Quando começam as horas baratas e ainda não indicou que a sua máquina está ligada.';
  @override
  String get nuGoedkoopTitel =>
      'Eletricidade barata agora';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Bom momento para: $apparaten. Barato até ${_as(tot)}.';
  @override
  String proefStartTitel(int dagen) =>
      'Experimente o SunMoment grátis durante $dagen dias';
  @override
  String proefStartUitleg(int dagen) =>
      'O período de teste começa quando toca no botão e dura $dagen dias. Depois, só a hora com mais sol de hoje continua grátis.';
  @override
  String get proefStartDicht =>
      'Depois do período de teste, isto fica bloqueado até comprar:';
  @override
  String proefStartPrijs(String prijs) =>
      'A versão completa custa $prijs, num só pagamento. Sem subscrição.';
  @override
  String proefStartKnop(int dagen) =>
      'Começar $dagen dias grátis';
  @override
  String proefGestart(int dagen) =>
      'O seu período de teste começou: está tudo desbloqueado durante $dagen dias.';
  @override
  String proefUitlegVast(int dagen) =>
      'O período de teste dura $dagen dias a partir do dia em que o começou.';
  @override
  String get winkelWegIos =>
      'De momento não é possível aceder à App Store. Abra a App Store, confirme que tem sessão iniciada e tente novamente.';
  @override
  String get geenAankoopIos =>
      'Não foi encontrada nenhuma compra nesta Conta Apple.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Última atualização automática: $tijd. Abra o SunMoment de vez em quando para as notificações continuarem certas.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'A notificação ${_das(tijd)} ainda não chegou.';
  @override
  String get hulpIntroIos =>
      'Assim as notificações continuam a chegar:';
  @override
  List<String> get hulpStappenIos => const [
        'Abra o SunMoment de vez em quando. Assim a app prepara as notificações dos próximos dias.',
        'Verifique se as notificações estão ligadas: Definições → Notificações → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Ative a Atualização em segundo plano: Definições → Geral → Atualização em segundo plano → SunMoment. O modo de poupança de energia pausa-a.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Mantenha premido um espaço vazio no ecrã principal. Depois adicione o widget do SunMoment.';
  @override
  String get vooruitTitel =>
      'Talvez haja sol hoje';
  @override
  String get vooruitTekst =>
      'A previsão do tempo é antiga. Abra o SunMoment para ver o plano de hoje.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'No seu período de teste: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten ciclo', other: '$beurten ciclos'),
        if (tips > 0) _plural(tips, one: '$tips dica', other: '$tips dicas'),
      ].join(' e ')}, ${approxKwh(kwh)} gastos${geld == null ? '' : '. Isso poupou-lhe cerca de $geld.'}';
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
      'Desde que começou, poupou-lhe ${approx(bespaard)}. O SunMoment custou $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Como funciona: a app escolhe os dias com mais sol, cerca de 2 ou 3 por semana, ${timer ? 'e diz-lhe para quantas horas programar o temporizador' : 'e diz-lhe a que horas ligar o aparelho'}. Dia cinzento? Então diz-lhe se vale a pena esperar.${knop ? ' Toque em «${timer ? timerGezet : gedaan}» quando o fizer; não precisa de se lembrar de mais nada.' : ''}'
      : 'Como funciona: todos os dias vê o que pode fazer hoje para poupar. Toque no botão quando o fizer: assim a app conta o que poupa.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Horas baratas hoje' : 'Horas baratas amanhã'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'A hora não importa';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Bateria esta noite ${approxPercent(pct)}' : 'Bateria amanhã à noite ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Com o seu preço da eletricidade, a hora não importa. Por isso a app não envia notificações.';
  @override
  String get ritmeElkeDag => 'Todos os dias';
  @override
  String get panelenOngeveer => 'Mais ou menos quantos painéis?';
  @override
  String panelenGeschat(String panelen) =>
      'A app conta então com $panelen. O plano é uma estimativa.';
  @override
  String get meerDetails => 'Mais detalhes';
  @override
  String get meesteZon => 'mais sol';
  @override
  String get panelenVraag =>
      'Tem painéis solares?';
  @override
  String get contractVraag =>
      'Como paga a eletricidade?';
  @override
  String get contractEen =>
      'O mesmo preço todo o dia';
  @override
  String get contractVast =>
      'Mais barata em horas fixas';
  @override
  String get contractUur =>
      'Um preço diferente a cada hora ou quarto de hora';
  @override
  String get contractHint =>
      'Veja a sua fatura. Dois ou mais preços diferentes por kWh: mais barata em horas fixas. Um preço, ou duas vezes o mesmo preço: o mesmo preço todo o dia.';
  @override
  String get contractDk =>
      clockTexts('Quase todos os operadores de rede cobram mais das 17:00 às 21:00. A app tem isso em conta.');
  @override
  String get contractUurGeen =>
      "A app não consegue mostrar os preços por hora da sua zona. Veja-os na app do seu comercializador.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Por agora a app já não mostra aqui os preços por hora: já não podemos usar esses preços. Veja-os na app do seu comercializador.";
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
      'Mais barato todo o fim de semana';
  @override
  String get extraBlok =>
      'Mais um período barato';
  @override
  String get weekendEigenUren =>
      'Outras horas baratas ao fim de semana';
  @override
  String get seizoenEigenUren =>
      'Outras horas baratas no verão ou no inverno';
  @override
  String get seizoenUitleg =>
      'Escolha os meses com outras horas. Nos outros meses valem as horas acima.';
  @override
  String get seizoenMaanden =>
      'Em que meses?';
  @override
  String get seizoenGeenMaand =>
      'Escolha pelo menos um mês. Sem um mês, estas horas nunca valem.';
  @override
  String get seizoenWeekendVoorrang =>
      'Ao fim de semana vale o que escolheu para o fim de semana, também nestes meses.';
  @override
  String get nlVoorstel =>
      'Normalmente é assim. Em algumas regiões é diferente: veja o seu contrato.';
  @override
  String get prijzenVraag =>
      'Quanto custa um kWh? Pode deixar vazio.';
  @override
  String get bandLaag =>
      'Grátis ou muito barato';
  @override
  String get bandDal =>
      'Horas baratas';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Uma parte do programa decorre nas horas baratas ($tijd).";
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
      'Hoje já não cabe nenhum momento barato.';
  @override
  String get heleDagGoedkoop =>
      'Hoje aplica-se o dia todo a sua tarifa mais baixa. A hora não importa.';
  @override
  String get eenPrijs =>
      'Paga o mesmo preço todo o dia. Então a hora não importa.';
  @override
  String get prijsUitnodiging =>
      'Indique os seus preços e veja quanto poupa.';
  @override
  String get prijzenInvullen =>
      'Indicar preços';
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
      'Lave a 30 °C em vez de 40 °C. Assim gasta só um terço a metade da eletricidade.';
  @override
  String get tipWasEco =>
      'Escolha o programa eco 40-60. Gasta em média menos 25\u00A0% de eletricidade do que o programa de algodão.';
  @override
  String get tipWasVol =>
      'Lave sempre com o tambor cheio.';
  @override
  String get tipVaatEco =>
      'Ponha a máquina de lavar loiça em eco. Poupa mais de 25\u00A0% de eletricidade.';
  @override
  String get tipVaatVol =>
      'Ligue a máquina de lavar loiça só quando estiver completamente cheia. Assim funciona menos vezes: sempre cheia em vez de três quartos cheia poupa quase 20\u00A0% de eletricidade.';
  @override
  String get tipVoorspoelen =>
      'Não passe a loiça por água quente antes.';
  @override
  String get tipLijn =>
      'Hoje está sol. Estenda a roupa lá fora em vez de usar a máquina de secar.';
  @override
  String get tipWarmtepomp =>
      'Uma máquina de secar com bomba de calor gasta cerca de 70\u00A0% menos eletricidade do que uma normal.';
  @override
  String get doeIk =>
      'Faço isso';
  @override
  String get nietVoorMij =>
      'Não é para mim';
  @override
  String get tipGeteld =>
      'Contado';
  @override
  String contractHintLand(String naam) =>
      'Na fatura chama-se: $naam.';
  @override
  String bron(String b) =>
      'Fonte: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} nas horas baratas';
  @override
  String tipScheelt(String x) =>
      'Poupa ${approx(x)} de cada vez.';
  @override
  String goedkoopWeek(int n) =>
      'Esta semana: ${_n(n, 'ciclo', 'ciclos')} nas horas baratas';
  @override
  String tipsAantal(int n) =>
      'Dicas seguidas: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Mais barato: $uren${weekend ? ', todo o fim de semana' : ''}${zondag ? ', todo o domingo' : ''}${feestdagen ? ' e nos feriados' : ''}';
  @override
  String get huisNieuweCode =>
      'Criar um novo código de ligação';
  @override
  String get huisNieuweCodeVraag =>
      'Faça isto se alguém tiver o código e não deva ver os seus ciclos, por exemplo num telemóvel antigo. Depois, este telemóvel só usa o novo código. Peça aos outros da família que introduzam em breve o novo código uma vez: até lá, quem tiver o código antigo ainda pode ver o que eles partilham.';
  @override
  String get huisNieuweCodeKnop =>
      'Criar novo código';
  @override
  String get huisNieuweCodeGemaakt =>
      'Novo código criado. Envie-o aos outros da família.';
  @override
  String get huisVerhuisd =>
      'Alguém da sua família criou um novo código. Peça o novo código e introduza-o abaixo.';
  @override
  String get huisOpnieuwKoppelen =>
      'Depois de repor uma cópia de segurança, este telemóvel já não está ligado à sua família. Ligue-o de novo.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Notificação agendada para ${_a(tijd)}.',
        DayNote.sent => 'Notificação enviada ${_as(tijd)}.',
        DayNote.heldBack => 'A notificação ${_das(tijd)} ainda não chegou: o Android está a retê-la.',
        DayNote.off => 'Sem notificação: a notificação da manhã está desligada.',
        DayNote.quiet => 'Sem notificação: as notificações estão em pausa.',
        DayNote.noForecast => 'Sem notificação: ainda não havia previsão.',
        DayNote.trialOver => 'Sem notificação: o período de teste terminou.',
        DayNote.trialNotStarted => 'Sem notificação: o período de teste ainda não começou.',
        DayNote.otherZone => 'Sem notificação: o telemóvel estava noutro fuso horário.',
        DayNote.noGoodMoment => 'Sem notificação: nenhum bom momento com sol.',
        DayNote.rhythm => 'Sem notificação: não é um dos seus dias mais soalheiros.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Sem notificação: o mesmo sol dos dias anteriores, em que já recebeu uma.',
        DayNote.notRun => 'Sem notificação: a app não conseguiu planear.',
      };
  @override
  String get meldingPerDag => 'Dia a dia';
  @override
  String get checkAllesGoed => 'Neste telemóvel está tudo pronto para a notificação.';
  @override
  String get fixMeldingen => 'Ativar notificações';
  @override
  String get fixBatterij => 'Abrir definição de bateria';
  @override
  String fixUitleg(String merk) => 'Ajuda para $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} da sua energia solar';
  @override
  String planScheelt(String money) => 'Este plano poupa-lhe cerca de $money';
  @override
  String get overzichtTitel =>
      "A sua poupança";
  @override
  String get dezeWeek => 'Esta semana';
  @override
  String get dezeMaand => 'Este mês';
  @override
  String get sindsBegin => 'Desde o início';
  @override
  String waardVanaf(String money, int year) =>
      'Quando a compensação acabar ($year), a mesma quantidade de sol próprio vale ${approx(money)}. O que fizer até lá continua abrangido pela compensação.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Estimativa: o que cada ciclo gasta, mais ou menos. Dinheiro: a energia extra do seu próprio sol, vezes o quanto um kWh dela vale mais do que um injetado na rede.'
      : 'Estimativa: o que cada ciclo gasta, mais ou menos.';
  @override
  String get overzichtSamen =>
      'A semana e o mês contam toda a família. Desde o início: só os seus ciclos.';
  @override
  String get voorwaarden => 'Termos';
  @override
  String get koopGeldTerug =>
      "Não gostou? Reembolso nos primeiros 14 dias após a compra.";
  @override
  String get ogVraag =>
      "Sem ligação à rede elétrica (casa, cabana, barco, autocaravana)";
  @override
  String get ogVraagUitleg =>
      'Para uma cabana, barco, autocaravana ou casa só com painéis e bateria. A app conta então em kWh e bateria, não em dinheiro.';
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
      'Volts × Ah ÷ 1000. Por exemplo: 12 V × 200 Ah = 2,4 kWh.';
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
      'Uma bateria de chumbo dura muito menos se a descarregar abaixo de metade. Também se desgasta se ficar muito tempo sem carregar por completo. Carregue-a por isso até ao fim de vez em quando.';
  @override
  String get ogVerbruik =>
      'Consumo por dia sem os aparelhos grandes';
  @override
  String get ogVerbruikUitleg =>
      'Frigorífico, luzes, bomba, carregamentos e o próprio inversor. Não a máquina de lavar: essa é a app que planeia.';
  @override
  String get ogSchatten =>
      'Ajude-me a estimar';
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
      'Está na chapa de características. Deixe vazio se não souber.';
  @override
  String get ogWaarschuw =>
      'Avisar-me na véspera de um dia apertado';
  @override
  String get ogKaartTitel =>
      'A sua bateria';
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
      isToday ? 'Hoje falta energia: poupe ou planeie o gerador.' : 'Amanhã falta energia: poupe ou planeie o gerador.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'A partir de ${weekdagLang(weekday)} fica apertado. Lave a roupa antes.';
  @override
  String get ogGeschat =>
      'Estimativa: a app não sabe quão carregada está a sua bateria.';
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
      'Demasiado potente para o seu inversor: $names.';
  @override
  String get ogKoudeWas =>
      "Uma lavagem a frio não aquece a água e precisa de muito menos eletricidade.";
  @override
  String get ogMeldingTitel =>
      'Amanhã vai ser apertado';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'A sua bateria vai provavelmente esgotar-se amanhã por volta ${_das(tijd)}. Poupe energia ou conte com o gerador.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'A sua bateria vai provavelmente esgotar-se amanhã. Poupe energia ou conte com o gerador.' : 'A sua bateria desce amanhã para ${approxPercent(pct)}. Poupe energia.';
  @override
  String get prijsKop => 'Contrato dinâmico';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Hora mais barata${nacht ? ' (esta noite)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'A eletricidade está cara ${isToday ? 'hoje' : 'amanhã'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "O preço de mercado está abaixo de zero ${isToday ? "hoje" : "amanhã"} ${_das(van)} ${_as(tot)}. A eletricidade é então a mais barata do dia. O que tem de funcionar de qualquer forma: nessa altura.";
  @override
  String prijsNegatiefNu(String tot) =>
      "O preço de mercado está abaixo de zero agora, até ${_as(tot)}. A eletricidade é agora a mais barata do dia. O que tem de funcionar de qualquer forma: agora.";
  @override
  String get prijsBron =>
      'Preços de mercado (contrato dinâmico): Energinet (www.energidataservice.dk), CC BY 4.0. A app ordena-os por dia.';
  @override
  String get schattingLabel =>
      "Estimativa";
  @override
  String get schattingLabelUitleg =>
      "Estimativa, não o preço de mercado. Toque para ver a explicação.";
  @override
  String get schattingUitlegTitel =>
      "Assim fazemos esta estimativa";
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
      "Os preços por hora na app são uma estimativa feita pela SunMoment. Não é o verdadeiro preço de mercado, e o preço verdadeiro pode ser diferente. Por isso, com uma estimativa, não vê um valor do que lhe custa um kWh.";
  @override
  String get schattingMethodeNu =>
      "O mercado de eletricidade publica todos os dias os preços por hora de amanhã. A app não tem esses preços para o seu país, por isso calculamo-los nós. Partimos dos preços de mercado de países vizinhos, tal como a Energinet os publica com uma licença aberta, e ajustamo-los com previsões de vento, sol e consumo de eletricidade na Alemanha e na Dinamarca.";
  @override
  String get schattingMethodeVooruit =>
      "Para os dias que ainda não têm preço, calculamos com antecedência. Olhamos apenas para os preços reais dos últimos dias nessa zona, e para o dia e a hora. Aqui não usamos previsões do tempo. Quanto mais longe, menos certo.";
  @override
  String schattingFout(String cent) =>
      "Em média, a estimativa afastou-se do preço verdadeiro cerca de $cent cêntimos por kWh.";
  @override
  String schattingTop3(int n) =>
      "Se olhar para as 3 horas mais baratas de um dia, a estimativa acertou em média $n em cada 10.";
  @override
  String schattingBand(int n) =>
      "Às vezes vê um intervalo: «provavelmente entre … e …». Em $n de cada 10 casos o preço verdadeiro ficou dentro desse intervalo.";
  @override
  String get schattingNietTeMeten =>
      "Não conseguimos medir isto para o seu próprio país, porque não temos o preço verdadeiro. Por isso medimos em zonas parecidas onde conhecemos o preço verdadeiro. No seu país a estimativa pode afastar-se mais.";
  @override
  String get schattingAchterafGemeten =>
      "Medimos isto comparando depois a estimativa com o preço verdadeiro.";
  @override
  String schattingGemetenOp(String waar) =>
      "Medido em: $waar.";
  @override
  String get schattingZekerHoog =>
      "Fiabilidade: alta.";
  @override
  String get schattingZekerMiddel =>
      "Fiabilidade: média. Use a estimativa como orientação, não como promessa.";
  @override
  String get schattingZekerLaag =>
      "Fiabilidade: baixa. Use a estimativa apenas como orientação aproximada.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Estes números foram atualizados a $datum.";
  @override
  String get schattingBronnenUitleg =>
      "A estimativa é trabalho nosso, feito a partir de dados abertos. Alterámos esses dados. Os autores desses dados não fizeram nem aprovaram a estimativa.";
  @override
  String get schattingNiet =>
      "Nada sobre si é enviado: a app só descarrega o ficheiro da sua zona de preço, igual para todos lá. Como em qualquer pedido, o servidor vê o seu endereço IP (veja a declaração de privacidade). Não usamos dados pagos do mercado de eletricidade, só dados abertos com licença ou com autorização escrita.";
  @override
  String get schattingTwijfel =>
      "Tem dúvidas? Veja a app do seu comercializador: lá está o seu preço verdadeiro.";
  @override
  String get schattingWebsite =>
      "Mais explicações no nosso site";
  @override
  String get schattingNietBeschikbaar =>
      "Neste momento não há estimativa do preço por hora para a sua zona. A app não usa então preços por hora.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "Em zonas parecidas com a sua, a estimativa afastou-se em média cerca de $cent cêntimos por kWh do verdadeiro preço de mercado.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Quais as horas exatamente mais baratas é difícil de dizer com alguns dias de antecedência. Das 3 horas mais baratas de um dia, a estimativa acertou em média só $n em cada 10, mais ou menos tantas vezes como olhar simplesmente para a semana anterior. A estimativa diz sobretudo se um dia vai ser barato ou caro.";
  @override
  String get schattingAchtervoegsel =>
      " (estimativa)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Os preços por hora na Nova Zelândia só chegam no próprio dia, normalmente ao longo da manhã.";
  @override
  String get prijsBronNz =>
      "Preços por hora na Nova Zelândia: previsão da Electricity Authority, CC BY 4.0. A app ordena-os por dia.";
  @override
  String prijsBronPse(String dag) =>
      "Preços por hora na Polónia: RCE da PSE S.A. (raporty.pse.pl), obtidos em $dag. A app tratou os dados e ordena-os por dia.";
  @override
  String get prijsOntarioRpp =>
      "A maioria das casas no Ontário paga uma tarifa fixa por períodos horários. Escolha isto só se o seu preço da eletricidade acompanhar o mercado hora a hora.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Previsivelmente barato${nacht ? ' (esta noite)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "O preço grossista previsto está abaixo de zero ${isToday ? "hoje" : "amanhã"} ${_das(van)} ${_as(tot)}. A eletricidade é então provavelmente a mais barata do dia. O que tem de funcionar de qualquer forma: nessa altura.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "O preço grossista previsto está abaixo de zero agora, até ${_as(tot)}. A eletricidade é agora provavelmente a mais barata do dia. O que tem de funcionar de qualquer forma: agora.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Preço grossista previsto durante o ciclo: em média $prijs por kWh. Num momento normal ($van–$tot) nesse dia: em média $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Preço grossista previsto abaixo de 0: $venster";
  @override
  String get prijsBronIeso =>
      "Preços por hora no Ontário: IESO. © Independent Electricity System Operator; veja os termos de utilização em www.ieso.ca. A app ordena-os por dia.";
  @override
  String get prijsSchattingBron =>
      'Preços horários estimados: uma estimativa nossa, não o preço da bolsa. Feita a partir dos preços de bolsa de países vizinhos (Fonte: Energinet, www.energidataservice.dk) e de previsões alemãs (Fonte: Bundesnetzagentur | SMARD.de), CC BY 4.0, modificados. O preço real pode ser diferente.';
  @override
  String get prijsBronAemo =>
      'Preços de mercado (contrato dinâmico) na Austrália. Fonte: AEMO. A app ordena-os por dia.';
  @override
  String tariefBedoelJe(String amount) =>
      'É demasiado para 1 kWh. Queria dizer $amount?';
  @override
  String get tariefTitel =>
      'O seu preço da eletricidade';
  @override
  String get tariefPrijsKort =>
      'Preço por kWh';
  @override
  String get tariefPrijsVraag =>
      'Quanto paga por kWh? Com impostos, taxas e IVA. Está na sua fatura.';
  @override
  String get tariefTerugKort =>
      'Valor por kWh injetado';
  @override
  String get tariefTerugVraag =>
      'Quanto recebe por cada kWh que injeta na rede? Se não receber nada, escreva 0.';
  @override
  String get tariefSaldeerVraag =>
      'Tenho compensação / o meu contador anda para trás';
  @override
  String get tariefSaldeerUitleg =>
      'A eletricidade que injeta é descontada da que retira da rede.';
  @override
  String get tariefSaldeerTot =>
      'Até ao fim de que ano?';
  @override
  String get tariefWeetNiet =>
      'Não sei';
  @override
  String get btwFout =>
      "Indique uma percentagem de 0 a 50, por exemplo 23 ou 6,5.";
  @override
  String get tariefFout =>
      'Escreva um valor por kWh, com vírgula ou ponto.';
  @override
  String tariefSchatting(String gap) =>
      'Estimativa para o seu país: um kWh que usa vale cerca de $gap mais do que um injetado.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Recebe algum pagamento pela energia injetada na rede? Então escreva a sua própria tarifa.';
  @override
  String get tariefUitnodiging =>
      'Escreva o seu preço da eletricidade para ver o que rende.';
  @override
  String get tariefInvullen =>
      'Escrever preço';
  @override
  String get metJouwTarief =>
      'com a sua tarifa';
  @override
  String get tariefSaldeert =>
      'Enquanto tiver compensação, escolher a hora poupa pouco na fatura.';
  @override
  String get tariefGeenVerschil =>
      'Com a sua tarifa, usar a eletricidade não vale mais do que injetá-la. Escolher a hora rende então pouco.';
  @override
  String maandBespaard(String money) =>
      'Isso poupou-lhe ${approx(money)}';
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
      '${samen ? 'Juntos: ' : ''}${_n(runs, 'ciclo', 'ciclos')} com energia solar, '
      'em ${_n(days, 'dia', 'dias')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Cerca de $kwh\u00A0kWh usados numa boa hora (estimativa)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Juntos: ' : ''}${_n(runs, 'ciclo', 'ciclos')} com energia solar esta semana, '
      'em ${_n(days, 'dia', 'dias')}';
  @override
  String get kaartSluiten => 'Fechar';
  @override
  String datumKort(DateTime d) => '${d.day} ${const [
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
  String pauzeTot(String datum) => 'Em pausa até $datum, inclusive';
  @override
  String pauzeKort(String datum) => 'em pausa até $datum, inclusive';
  @override
  String pauzeVandaag(String datum) => 'Notificações em pausa até $datum, inclusive';
  @override
  String pauzeCheck(String datum) =>
      'As suas notificações estão em pausa até $datum, inclusive.';
  @override
  String get pauzeWeerAan => 'Voltar a ligar';
  @override
  String get snelMorgenKort => 'Amanhã';
  @override
  String get snelMorgenLang => 'Plano de amanhã';
  @override
  String get snelDelenKort => 'Partilhar';
  @override
  String get snelDelenLang => 'Partilhar o plano';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'O seu kit solar de varanda não tinha tanto sol desde ${d.day} de ${maandNaam(d.month)}.'
      : 'O seu telhado não tinha tanto sol desde ${d.day} de ${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'O seu kit solar de varanda não tinha tanto sol há $maanden meses.'
      : 'O seu telhado não tinha tanto sol há $maanden meses.';
  @override
  String get perWeekKop => 'Por semana';
  @override
  String get perWeekGeleerd => 'É o número de vezes que os ligou.';
  @override
  String get kloptGisteren => 'Ontem estava certo?';
  @override
  String get weetJePrecies => 'Sabe o valor exato? Introduza os kWh';
  @override
  String get nietPerWeek => 'nunca';
  @override
  String zetTimerOp(String uren) => 'Defina $uren no temporizador';
  @override
  String klaarRondZin(String tijd) => 'Termina por volta ${_das(tijd)}.';
  @override
  String startZelfRond(String tijd) => 'Começa automaticamente por volta ${_das(tijd)}.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Defina ${_plural(n, one: 'o temporizador', other: 'os temporizadores')} '
      '${vanaf == null ? 'amanhã de manhã' : 'amanhã, a partir ${_das(vanaf)}'}.';
  @override
  String planVoor({required bool isToday}) =>
      'O seu plano para ${isToday ? 'hoje' : 'amanhã'}';
  @override
  String get kiesEerstTimer => 'Escolha primeiro o seu temporizador';
  @override
  String voorstelLabel(String namen) => 'sugestão: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Guardado. Mais ${_n(n, 'dia', 'dias')} e a previsão adapta-se aos seus painéis.';
  @override
  String get opbrengstLeert =>
      'Guardado. A previsão adapta-se aos seus painéis.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'A app conta agora com ${percent(pct)} ${lager ? 'menos' : 'mais'}. Aprendeu-o com ${_n(dagen, 'dia', 'dias')} que introduziu.';
  // begin il
  @override
  String get ilTitel =>
      'Aprender com o seu inversor';
  @override
  String get ilUitleg =>
      'À noite, a app lê quanta eletricidade os seus painéis produziram nesse dia. Assim a previsão ajusta-se cada vez melhor ao seu telhado. O aparelho tem de medir todos os seus painéis.';
  @override
  String get ilWacht =>
      'Ainda não há nenhum dia completo medido. Abra a app duas noites seguidas, depois do pôr do sol e em casa.';
  @override
  String ilControle(int n) =>
      'Dias medidos: $n de 5. Depois disso, a app aprende com eles.';
  @override
  String ilAnders(String paneel) =>
      'A medição está muito longe do que a app prevê. Por isso a app não aprende com ela. O aparelho mede todos os seus painéis? Os seus dados em «$paneel» estão certos?';
  @override
  String ilLeert(int n) =>
      'A app está a aprender com os seus painéis. Dias medidos: $n.';
  @override
  String get ilWeg =>
      'Os dias medidos foram apagados. O que introduziu fica.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'A app conta agora com ${percent(pct)} ${lager ? 'menos' : 'mais'}. Aprendeu-o com a sua produção medida.';
  @override
  String get ilFactorGoed =>
      'A previsão corresponde à sua produção medida.';
  @override
  String ilMarge(int pct) =>
      'Em 4 de cada 5 dias, os seus painéis produziram no máximo ${percent(pct)} a mais ou a menos do que o previsto.';
  @override
  String ilWaakhond(String titel) =>
      '«$titel» está ligado? Então também conta o que a própria app mede. O que introduz tem prioridade.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'A previsão corresponde ao que introduziu (${_n(dagen, 'dia', 'dias')}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Aproveite ${isToday ? 'hoje' : 'amanhã'}: depois vêm provavelmente '
      '${switch (n) { 2 => 'dois', 3 => 'três', _ => 'alguns' }} dias com muito menos sol.';
  @override
  String get grijsNa => ' Depois, menos sol.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Por semana: $lijst.${geleerd ? ' É o número de vezes que os ligou.' : ''}';
  @override
  String get voorstelAanpassen => 'Ajustar';
  @override
  String get hoeVaakPerWeek =>
      'Quantas vezes por semana trabalha cada aparelho?';
  @override
  String get geenVoorstel => 'Sem sugestão';
  @override
  String heroTimerNu(String namen) => 'Defina já o temporizador: $namen';
  @override
  String heroAanNu(String namen) => 'Ligue agora: $namen';
  @override
  String get statusTimerNu => 'Definir temporizador já';
  @override
  String get statusAanNu => 'Ligar agora';
  @override
  String get timerGezet => 'Temporizador definido';
  @override
  String timerGezetRond(String tijd) =>
      'Temporizador definido · começa por volta ${_das(tijd)}';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'Temporizador definido: $apparaat';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Previsto ${isToday ? 'hoje' : 'amanhã'}: ${approxKwh(kwh)} do seu telhado';
  @override
  String get koopGratis => 'Continua grátis: a hora com mais sol de hoje.';
  @override
  String get koopOok => 'Compre uma vez e tem também:';
  @override
  List<String> get koopPunten => const [
        'O seu plano com as definições do temporizador',
        'Notificações',
        'Amanhã e os próximos dias',
        'O widget',
        'Carro e termoacumulador',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: a funcionar';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Registado.'
          : '${actieAangezet(apparaat)}. Registado.';
  @override
  String aangezetOm(String tijd) => 'Ligado ${_as(tijd)}';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => 'A funcionar: $apparaat';
  @override
  String get opbrengstFout => 'Introduza um número, por exemplo 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Ontem a app previa $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Isso é mais do que os seus painéis podem dar num dia. Diz Wh? Então divida por 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'As horas são as de $plaats. As notificações ficam em pausa enquanto o telemóvel estiver noutro fuso horário.';
  @override
  String zonweekBespaard(String money) => 'Poupado desde o início: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'A partir de $year, isto poupa-lhe cerca de $money';
  @override
  String get waakhond => 'Vigilante da produção';
  @override
  String get waakhondUnknown =>
      'Ainda não há dados suficientes. Introduza de vez em quando a produção do dia, e a app verifica se os seus painéis produzem o que deviam.';
  @override
  String waakhondHealthy(int pct) =>
      'Os seus painéis produzem cerca de ${percent(pct)} do que a app espera. Parece estar tudo bem.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Os seus painéis produzem cerca de ${percent(pct)} do que a app espera: um pouco menos do que o normal. Vá acompanhando (sombra, sujidade?).';
  @override
  String waakhondCheck(int pct) =>
      'Há algum tempo que os seus painéis produzem só cerca de ${percent(pct)} do que a app espera. Verifique o sistema: veja a app do inversor e contacte o instalador enquanto a garantia estiver em vigor.';
  @override
  String get voerOpbrengstIn => 'Introduzir a produção de ontem';
  @override
  String get opbrengstVraag =>
      'Quantos kWh mostrou a app do inversor para ontem?';
  @override
  String get opbrengstVeld => 'Produção de ontem';
  @override
  String get waakhondUitlegTitel => 'O que faz o vigilante?';
  @override
  String get waakhondUitleg =>
      'Todos os dias, a app calcula quanta eletricidade os seus painéis deviam produzir.\n\nDe vez em quando, introduza o que a app do inversor mostra. O vigilante compara então esses dois números. Só contam os dias com sol suficiente.\n\nQuando tiver introduzido pelo menos 5 desses dias, o vigilante compara a média dos últimos dias introduzidos (no máximo 20) com o que era esperado. Vê o resultado aqui, no ecrã Hoje. Se for claramente baixo demais, algo pode estar errado: um inversor que falha muitas vezes, um painel avariado, sujidade ou sombra nova.\n\nA app também usa o que introduz para ajustar a previsão. Os dias recentes contam mais.\n\nSe não introduzir nada, o vigilante não faz nada.';
  @override
  String get begrepen => 'Percebi';
  @override
  String get opslaan => 'Guardar';
  @override
  String get annuleren => 'Cancelar';
  @override
  String get opbrengstBedankt => 'Guardado. O vigilante está atento.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Hoje' : 'Amanhã';
    final dayLower = isToday ? 'hoje' : 'amanhã';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} menos por causa do calor no kit solar de varanda (estimativa).'
          : '$day ${approxPercent(pct)} menos por causa do calor no telhado (estimativa).',
      ExplanationKind.heavyClouds =>
        'Nuvens espessas $dayLower: os seus painéis produzem pouco.',
      ExplanationKind.mixedClouds =>
        '$day provavelmente com sol e nuvens: o sol vem e vai.',
      ExplanationKind.evenGrey =>
        '$day provavelmente cinzento uniforme (nevoeiro ou uma camada fina de nuvens): os seus painéis produzem menos todo o dia.',
      ExplanationKind.clearCool =>
        'Céu limpo e fresco o suficiente — condições ótimas para os seus painéis.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: céu limpo, mas nesta altura do ano o sol está baixo demais para o seu kit solar de varanda.'
          : '$day: céu limpo, mas nesta altura do ano o sol está baixo demais para o seu telhado.',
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
      '$name: defina $uren no temporizador hoje à noite. Assim termina amanhã por volta ${_das(tijd)}.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: defina $uren no temporizador hoje à noite. Assim começa amanhã por volta ${_das(tijd)}.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: defina hoje à noite a hora de fim para ${_a(tijd)}.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: ligue amanhã ${_as(tijd)}.';
  @override
  String avondTeVer(String name) =>
      '$name: ainda é cedo demais para o temporizador — defina-o amanhã de manhã.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: ainda é cedo demais para o temporizador — defina-o a partir ${_das(tijd)}.';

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
  String get widgetPinTitel => 'Ponha o SunMoment no ecrã principal';
  @override
  String get widgetPinUitleg => 'Veja o plano de hoje sem abrir a app.';
  @override
  String get widgetPinKnop => 'Adicionar widget';
  @override
  String get nietNu => 'Agora não';

  @override
  String get feedbackTitel => 'Feedback e ajuda';
  @override
  String get feedbackRij => 'Envie-nos uma mensagem';
  @override
  String feedbackNaar(String email) => 'O nosso endereço de e-mail: $email';
  @override
  String get feedbackUitleg =>
      'Algo não está bem, ou tem uma ideia? A sua mensagem segue pela sua própria app de e-mail ou de mensagens. Escreva em português, à vontade.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
        FeedbackKind.fout => 'Algo está errado',
        FeedbackKind.zin => feedbackZin,
        FeedbackKind.idee => 'Ideia',
        FeedbackKind.melding => 'A notificação não chega',
        FeedbackKind.anders => 'Outro assunto',
      };
  @override
  String get feedbackBericht => 'A sua mensagem';
  @override
  String get feedbackTechInfo => 'Incluir informação técnica';
  @override
  String get feedbackTechUitleg =>
      'Ajuda a resolver problemas. Sem nome nem morada, mas com o seu local e as suas definições: em baixo vê exatamente o que é incluído. A sua app de e-mail envia, no entanto, o seu endereço de e-mail.';
  @override
  String get feedbackVersturen => 'Enviar';
  @override
  String get feedbackKopieer => 'Copiar';
  @override
  String get feedbackGekopieerd =>
      'Copiado. Cole-o num e-mail ou numa mensagem.';
  @override
  String get feedbackGeenApp =>
      'Não foi encontrada nenhuma app para enviar. O texto foi copiado; cole-o num e-mail ou numa mensagem.';
  @override
  String get feedbackGeenAppVraag =>
      'Não foi encontrada nenhuma app para enviar. Copiar o texto para o colar num e-mail ou mensagem?';
  @override
  String get techInfoKop => 'Informação técnica (pode apagar)';
  @override
  String get beoordeel => 'Avaliar o SunMoment';
  @override
  String get checkTitel => 'Verificar notificações';
  @override
  String checkToestemming(bool ok) => ok
      ? 'As notificações do SunMoment estão ligadas'
      : 'As notificações do SunMoment estão desligadas';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'A categoria «$naam» está ligada'
      : 'A categoria «$naam» está desligada no Android';
  @override
  String get checkBatterijOfStop =>
      "A poupança de bateria pode bloquear a notificação. Ou forçou a paragem do SunMoment nas definições do telemóvel? Então as notificações previstas desaparecem até voltar a abrir a app.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Bateria: sem restrições'
      : 'A poupança de bateria pode bloquear a notificação';
  @override
  String checkGepland(bool ok) => ok
      ? 'A próxima notificação da manhã está agendada'
      : 'Nenhuma notificação da manhã agendada. É normal com pouco sol, ou quando não é um dos seus dias com mais sol.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'A app ainda não se atualizou sozinha. Isso acontece no prazo de um dia.'
      : 'Última atualização automática: $tijd';
  @override
  String get openAppInstellingen => 'Abrir definições da app';

  @override
  String weetjesTitel(Country c) => 'Bom saber';

  static const _umDeCadaVez = (
    'Ligue os aparelhos um de cada vez',
    'As máquinas de lavar roupa e loiça gastam mais energia enquanto aquecem a água. Ligando-as uma de cada vez, mais desse consumo cabe na sua energia solar.',
  );
  static const _bateriaContas = (
    'Bateria doméstica: faça as contas primeiro',
    'Uma bateria leva muitas vezes muitos anos a pagar-se. Faça as contas com o seu próprio consumo.',
  );
  static const _secarComAlguem = (
    'Use a máquina de secar só com alguém em casa',
    'Os especialistas em segurança aconselham a não usar a máquina de secar quando não está ninguém em casa. Coloque um detetor de fumo na divisão onde ela está.',
  );

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
        Country.nl => const [
            (
              'A compensação acaba de uma vez a 1 de janeiro de 2027',
              'Não há redução gradual. A partir daí, a eletricidade que consome vale muito mais do que a que injeta na rede.',
            ),
            (
              'Um contrato fixo normalmente não mantém a compensação',
              'A partir de 2027 paga imposto sobre a energia e IVA sobre toda a eletricidade da rede, também com contrato fixo. Só se o seu contrato prometer literalmente a compensação pode ser diferente. Leia-o.',
            ),
            (
              'A partir de 2027: consumir vale cerca de 0,22⁠–⁠0,30 € por kWh',
              'Injetar na rede quase não rende nada líquido na maioria dos contratos fixos: de 0 a 3 cêntimos por kWh.',
            ),
            (
              'Não desligue os seus painéis',
              'Com um contrato fixo, não compensa. Só com um contrato dinâmico, com preços negativos, pode fazer sentido.',
            ),
            (
              'Uma bateria doméstica normalmente (ainda) não compensa',
              'Dura muitas vezes cerca de 10 anos, mas recuperar o investimento pode levar 15 anos ou mais. Não há subsídio.',
            ),
            _umDeCadaVez,
            // Weetjes editor (Netherlands), research of 27 November 2026:
            // sources in weetjes_bronnen.dart.
            (
              'A rede está mais carregada das 16:00 às 21:00',
              'O governo pede para usar menos eletricidade nessas horas. Luz, portátil, TV e cozinhar não são problema.',
            ),
            (
              'Painéis no seu telhado: em geral sem licença',
              'Os painéis têm de ter a mesma inclinação do telhado. Às vezes é preciso licença, por exemplo se o plano local não o permitir. A sua câmara municipal sabe.',
            ),
            (
              'Registe os seus painéis solares',
              'É obrigatório por lei e faz-se em energieleveren.nl. O operador de rede precisa dessa informação.',
            ),
            (
              'Registe também a sua bateria doméstica',
              'A sua bateria está ligada à rede e tem uma potência de 0,8\u00A0kW ou mais? Então registe-a pessoalmente em energieleveren.nl.',
            ),
            (
              'Painéis solares na sua casa: IVA a 0\u00A0%',
              'A instalação também não paga IVA. Painéis com várias funções, como os PVT, os coletores solares ou os painéis em janelas, têm IVA a 21\u00A0%.',
            ),
            (
              'IVA sobre a energia injetada: em geral nada a fazer',
              'Quem injeta eletricidade na rede é oficialmente sujeito passivo de IVA. Sem número de IVA e com no máximo 15\u00A0000 watts-pico de painéis, não tem de fazer nada.',
            ),
            (
              'Maio é o mês com mais sol',
              'Em maio, o sol brilha em média 223 horas nos Países Baixos, mais do que em qualquer outro mês.',
            ),
            (
              'Em dezembro, dez vezes menos sol do que em junho',
              'Ao longo de um dia inteiro, a radiação solar em dezembro é só um décimo da de junho. No inverno os seus painéis produzem muito menos.',
            ),
            (
              'Na costa oeste é onde há mais sol',
              'Também nas ilhas Frísias ocidentais. Com vento do mar, a água fria faz com que se formem menos cúmulos.',
            ),
            (
              'No verão o sol é mais forte por volta da uma e meia',
              'Não ao meio-dia: nos Países Baixos, no verão, o sol está mais alto por volta da uma e meia. É aí que é mais forte.',
            ),
            (
              'Em 2025 a eletricidade teve preço negativo durante 581 horas',
              'Foi na bolsa de eletricidade, cerca de 7\u00A0% do ano. A causa: mais eletricidade solar e eólica do que o necessário, em dias de sol e vento na primavera e no verão.',
            ),
            (
              'Máquina de lavar loiça: escolha o programa eco',
              'Demora mais, mas gasta mais de 25\u00A0% menos eletricidade do que o programa normal. Pô-la sempre cheia em vez de a três quartos poupa ainda quase 20\u00A0%.',
            ),
          ],
        Country.be => const [
            (
              'Injetar na rede rende pouco',
              'Recebe apenas alguns cêntimos por kWh que injeta na rede. A eletricidade da rede custa facilmente 25 cêntimos ou mais. Consumir a sua própria energia solar é o que mais poupa.',
            ),
            (
              'Tarifa de capacidade: evite picos grandes',
              'Todos os meses, o operador de rede mede o quarto de hora em que tira mais eletricidade da rede. Paga pela média desses picos mensais em 12 meses, no mínimo 2,5 kW. Ligue os aparelhos um de cada vez, não ao mesmo tempo.',
            ),
            (
              'Horas baratas da rede das 11:00 às 17:00',
              'Desde 2026, a tarifa bi-horária tem horas baratas todos os dias das 11:00 às 17:00, além da noite. Isso coincide com as horas de sol.',
            ),
            (
              'Sistemas antigos: contador a andar para trás até 2030',
              'Os sistemas até 10\u00A0kW de antes de 2024 mantêm-no até ao fim de 2030, também com contador digital. Para eles, escolher a hora rende pouco por agora. Os sistemas mais recentes ou maiores não o têm.',
            ),
            (
              'Painéis plug-in: fique abaixo de 800 W',
              'Abaixo de 800 W, com contador digital, não precisa de os registar. Com um contador antigo, tem de informar a Fluvius no prazo de 30 dias.',
            ),
            (
              'Veja o seu consumo no Mijn Fluvius',
              'Com um contador digital, vê aí, por quarto de hora, o que retira da rede e o que injeta.',
            ),
            (
              'Bruxelas: novas tarifas de rede em 2028 e 2030',
              'A partir de 1 de janeiro de 2028, parte da tarifa de rede depende da potência disponível em sua casa, não da hora a que consome. A partir de 1 de janeiro de 2030 há três blocos: ponta 17:00\u2060–\u206022:00, dia 07:00\u2060–\u206017:00, noite 22:00\u2060–\u206007:00.',
            ),
            (
              'A tarifa noturna exclusiva acaba a 1 de janeiro de 2028',
              'Nessa altura acaba de vez a tarifa noturna exclusiva para o termoacumulador ou o aquecimento por acumulação, e também o sinal que os liga. Até lá, a rede liga esse termoacumulador: não precisa de temporizador.',
            ),
            _bateriaContas,
            (
              'Use a máquina de secar quando estiver em casa',
              'Os bombeiros aconselham isto. Tenha um detetor de fumo a funcionar.',
            ),
            // Belgium editor, research of 27 November 2026.
            (
              'Julho é o mês mais soalheiro, não junho',
              'Em junho os dias são mais longos, mas é em julho que o sol brilha mais, em média. É o que mede o instituto meteorológico belga (KMI) em Uccle.',
            ),
            (
              'Contrato dinâmico: um preço por quarto de hora',
              'Com um contrato dinâmico, o preço da sua eletricidade muda a cada quarto de hora. Os preços de amanhã são conhecidos um dia antes. Precisa de um contador digital.',
            ),
            (
              'Termoacumulador com bomba de calor: água quente solar',
              'Um termoacumulador com bomba de calor gasta muito menos eletricidade do que um elétrico comum. Deixe-o aquecer a água quando os painéis produzem, perto do meio-dia.',
            ),
            (
              'Injetar na rede não conta para o seu pico',
              'Para a tarifa de capacidade só conta a eletricidade que tira da rede. Se os seus painéis injetarem muita eletricidade, o seu pico não sobe.',
            ),
            (
              'Tarifas de rede 2027: cerca de 498\u00A0€ por ano',
              'Em 2027, uma família média na Flandres paga cerca de 498\u00A0€ de tarifas de rede pela eletricidade, com IVA. São mais 35\u00A0€ do que em 2026.',
            ),
            (
              'Um contador digital para todos até julho de 2029',
              'O mais tardar a 1\u00A0de julho de 2029, todos os contadores antigos da Flandres têm de ser substituídos por um contador digital.',
            ),
            (
              'O Stroomvoorspeller mostra o sol e o vento',
              'Este site do governo flamengo estima a cada hora quanta eletricidade vem do sol e do vento, também por município. Há também uma previsão para amanhã.',
            ),
            (
              'Tarif Impact: três preços por dia',
              'Com um contador digital pode pedir ao seu comercializador a tarif Impact. A rede custa menos das 01:00 às 07:00 e das 11:00 às 17:00, e mais das 17:00 às 22:00.',
            ),
            (
              'O fim de semana também tem horas caras',
              'Desde 2026 o fim de semana já não é todo barato na tarifa bi-horária. Também ao sábado e ao domingo a eletricidade custa mais das 07:00 às 11:00 e das 17:00 às 22:00.',
            ),
            (
              'Contador digital: grátis, para todos até ao fim de 2029',
              'Trocar um contador antigo por um digital é grátis. Até 31\u00A0de dezembro de 2029, todos os contadores da Valónia deverão ser digitais.',
            ),
            (
              'Bruxelas: contador inteligente a pedido, sem custo extra',
              'Cada família de Bruxelas pode pedir à Sibelga que instale um contador inteligente sem custo extra. Só paga por uma nova ligação ou por um contador adicional.',
            ),
            (
              'Bruxelas: o fim de semana todo em tarifa baixa',
              'Com um contador bi-horário em Bruxelas paga a tarifa baixa à noite, todo o fim de semana e nos feriados oficiais. A tarifa alta só se aplica nos dias úteis, durante o dia.',
            ),
          ],
        Country.de => const [
            (
              'Consumir a sua própria energia é o que mais compensa',
              'Os novos sistemas pequenos recebem cerca de 7,7 cêntimos por cada kWh enviado para a rede (2026). A eletricidade da rede custa em média cerca de 37 cêntimos. Por isso, cada kWh que consome vale muito mais.',
            ),
            (
              'Lei dos picos solares: use eletricidade ao meio-dia',
              'Desde 25 de fevereiro de 2025, os novos sistemas sem contador inteligente só podem enviar para a rede até 60\u00A0% da sua potência de pico. Com contador inteligente, não há remuneração quando os preços na bolsa são negativos.',
            ),
            (
              'Solar de varanda: a eletricidade injetada quase não rende',
              'Os sistemas de varanda podem ter até 800 W de inversor e 2000 W de painéis. Registe-os no Marktstammdatenregister. A eletricidade que vai para a rede quase nunca é paga.',
            ),
            _umDeCadaVez,
            (
              'Bateria doméstica: faça as contas primeiro',
              'Uma bateria não compensa em todas as casas. Depende do preço da eletricidade, do que recebe pela injeção e de quanta eletricidade gasta à noite.',
            ),
            (
              'Use a máquina de secar só com alguém em casa',
              'A Stiftung Warentest aconselha a não deixar a máquina de secar a trabalhar sem vigilância, por exemplo quando sai de casa. Coloque um detetor de fumo na divisão onde ela está.',
            ),
            (
              'Carregador ou bomba de calor: a rede pode limitá-lo',
              'O operador de rede pode limitar a potência de novos carregadores, bombas de calor e baterias, mas nunca os desliga. Uma tarifa de rede mais barata por horário só existe com um destes aparelhos. Vale então para toda a eletricidade do mesmo contador.',
            ),
            // Weetjes editor for Germany, research of 27 November 2026.
            (
              'Sem IVA nos painéis solares e na bateria',
              'Não paga IVA pelos painéis solares na sua casa ou perto dela. O mesmo vale para o inversor, a montagem e uma bateria doméstica.',
            ),
            (
              'Arrendatário ou condómino: pode pedir painéis de varanda',
              'Um senhorio deve, em princípio, permitir painéis de varanda; um aspeto diferente não basta para dizer não, decidiu o Tribunal Federal de Justiça. Num condomínio, os proprietários também devem permitir, mas decidem como.',
            ),
            (
              'Sem imposto sobre o rendimento pela sua energia solar',
              'O que painéis até 30\u00A0kWp numa moradia rendem está isento de imposto sobre o rendimento. Também o pagamento pela eletricidade que envia para a rede.',
            ),
            (
              'Todos os comercializadores têm de oferecer uma tarifa dinâmica',
              'Desde 2025, todos os comercializadores de eletricidade têm de oferecer uma tarifa dinâmica. Para isso precisa de um contador inteligente. Pode pedi-lo; um valor único até 100\u00A0euros é considerado razoável.',
            ),
            (
              'O preço de bolsa muda a cada quarto de hora',
              'Desde outubro de 2025, a bolsa de eletricidade fixa um preço por cada quarto de hora. As ofertas para o dia seguinte têm de chegar até às 12:00, por isso à tarde já se sabem os preços de amanhã.',
            ),
            (
              '573 horas com preço negativo',
              'Em 2025, o preço de bolsa da eletricidade foi negativo durante 573 horas, mais do que em 2024 (457 horas). Com uma tarifa dinâmica, essas horas são o momento mais barato para lavar roupa.',
            ),
            (
              'Muito menos sol no inverno',
              'Em junho e julho caem em média mais de 160\u00A0kWh de luz solar em cada metro quadrado; em dezembro, menos de 20\u00A0kWh. Os seus painéis produzem muito menos no inverno.',
            ),
            (
              'Dias frios e soalheiros são bons para os painéis',
              'Os painéis solares funcionam melhor quando está frio. Um dia limpo e frio dá por isso bastante eletricidade.',
            ),
            (
              'Uma lavagem curta não poupa eletricidade',
              'Um programa curto poupa tempo, não energia. A temperatura conta muito mais do que a duração. Para roupa normal, escolha o programa Eco.',
            ),
            (
              'Máquina da loiça: não passe a loiça por água antes',
              'Uma máquina da loiça cheia no programa Eco gasta menos do que lavar à mão. Não passe a loiça por água antes, sobretudo não com água quente.',
            ),
            (
              '2025: ano recorde de eletricidade solar',
              'Em 2025, 16\u00A0% da eletricidade produzida na Alemanha veio de painéis solares: 70,1\u00A0mil milhões de kWh. É o valor mais alto num ano inteiro desde o início da contagem, em 2018.',
            ),
            (
              'Partilhar a sua eletricidade solar',
              'Desde 1 de junho de 2026, o seu operador de rede tem de permitir partilhar a eletricidade da sua instalação com outras pessoas da sua área de rede (energy sharing). O resto da eletricidade, essas pessoas continuam a comprá-lo a um comercializador.',
            ),
          ],
        Country.at => const [
            (
              'O autoconsumo costuma valer mais',
              'Muitos comercializadores pagam apenas cerca de 2⁠–⁠6 cêntimos por cada kWh injetado (2026). A OeMAG paga o preço de mercado, fixado de novo todos os meses. A eletricidade da rede custa muito mais.',
            ),
            (
              'Novas instalações: injeção limitável a 70\u00A0%',
              'Em instalações novas ou ampliadas, o operador de rede pode limitar a injeção a 70\u00A0% da potência dos painéis. Uma casa injeta assim só cerca de 2\u00A0% menos por ano. Ao meio-dia com sol, consuma mais a sua energia.',
            ),
            _umDeCadaVez,
            (
              'Bateria doméstica: faça as contas primeiro',
              'Uma bateria leva muitas vezes muitos anos a pagar-se. Alguns estados federados dão um subsídio, por exemplo o Burgenland. Faça as contas com o seu próprio consumo.',
            ),
            _secarComAlguem,
            (
              'Verão: rede mais barata das 10:00 às 16:00',
              'De 1 de abril a 30 de setembro, a tarifa de rede por kWh é 20\u00A0% mais baixa todos os dias das 10:00 às 16:00 (2026). Este horário volta em 2027. Precisa de um contador inteligente que meça o consumo a cada quarto de hora.',
            ),
            // Austria weetjes editor, 27 November 2026 (sources in
            // weetjes_bronnen.dart).
            (
              'Partilhar energia solar sem criar uma associação',
              'Com a nova lei da eletricidade (ElWG), pode partilhar energia solar também através de um contrato entre particulares (P2P). Já não precisa de criar uma associação. O preço é combinado por si, até pode ser grátis.',
            ),
            (
              'Comunidade de energia: menos encargos na energia partilhada',
              'Numa comunidade de energia renovável (EEG), a energia partilhada não paga imposto sobre a eletricidade nem a contribuição para as renováveis. Na zona local ou regional, a tarifa de rede também é mais baixa.',
            ),
            (
              'Um pico curto ao ligar não conta por si só',
              'Para o novo preço do seu pico mais alto conta a média de um quarto de hora inteiro. Alguns minutos de muita potência ao ligar um aparelho não tornam esse quarto de hora caro por si só.',
            ),
            (
              'Desde outubro de 2027: rede mais barata em noites de inverno',
              'De 1 de outubro a 31 de março, a tarifa de rede será mais baixa todas as noites das 23:00 às 05:00, pela primeira vez em outubro de 2027. O operador de rede tem de conseguir ler o seu contador inteligente a cada quarto de hora.',
            ),
            (
              'Medição ao quarto de hora: muitas vezes tem de a ativar',
              'Para a tarifa de rede mais barata no verão precisa de um contador inteligente que meça a cada quarto de hora. Normalmente pode ativá-lo no portal de cliente.',
            ),
            (
              'Um contrato dinâmico não serve a todos',
              'Com um contrato dinâmico o preço muda a cada hora ou até a cada quarto de hora, e só conhece os preços na véspera. Se usa eletricidade sobretudo de manhã cedo e à noite, segundo o ministério uma tarifa fixa é provavelmente melhor.',
            ),
            (
              'Tarifa social: 6 cêntimos por kWh de energia',
              'Se está isento da taxa ORF (não como estudante), paga só 6 cêntimos por kWh pela energia, até 2.900 kWh por ano. A rede, os impostos e as taxas somam-se.',
            ),
            (
              'Bomba de calor: até 5.000 € de apoio em 2027',
              'Se trocar um aquecimento a gasóleo, gás, carvão ou acumuladores elétricos por uma bomba de calor, recebe até 5.000 € em 2027, enquanto houver verba. Peça antes de encomendar: trabalho anterior não conta.',
            ),
            (
              'O sol varia muito de região para região',
              'Em Neusiedl am See o sol brilha em média cerca de 2.100 horas por ano; em Krimml, só cerca de 1.360 horas. A energia solar que produz depende muito do sítio onde vive.',
            ),
            (
              'Cerca de 11 GW de painéis solares',
              'No fim de 2025, a Áustria tinha cerca de 11 GW de painéis solares. Só em 2025 juntaram-se cerca de 1,8 GW.',
            ),
            (
              'Mais carros elétricos do que a gasolina e gasóleo juntos',
              'Em outubro de 2026 foram matriculados na Áustria 8.434 carros elétricos novos. Pelo segundo mês seguido, foram mais do que os carros novos a gasolina e gasóleo juntos.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Solar plug-in: menos de 800 W',
              'Abaixo de 800 watts não precisa de contrato de acesso à rede. Informe o operador de rede duas semanas antes de o ligar.',
            ),
            (
              'A partir de 2027: o seu quarto de hora mais alto vai contar',
              'A partir de 2027, o operador de rede cobra também pelo seu quarto de hora mais alto do mês. A data de início varia consoante a zona de rede. O mais tardar a 1 de julho de 2028 aplica-se a todos. Ligue os aparelhos grandes um a seguir ao outro: assim o pico fica baixo.',
            ),
          ],
        Country.ch => const [
            (
              'Consumir a sua própria energia rende cerca de 15⁠–⁠20 Rp a mais por kWh do que injetá-la',
              'Em 2026, a eletricidade da rede custa cerca de 27,7 Rp por kWh (mediana). A energia solar injetada rende 6⁠–⁠13 Rp, conforme a sua empresa de eletricidade.',
            ),
            (
              'Consumir a sua própria energia é o que mais compensa',
              'A partir de 1 de janeiro de 2027, a eletricidade da rede custa cerca de 26,5 Rp por kWh (mediana). A energia injetada rende muito menos, por isso consumi-la poupa mais.',
            ),
            (
              "Muitos operadores de rede: injeção até 70\u00A0%",
              "Muitos operadores de rede (como a CKW e a WWZ) só deixam as instalações novas e as que têm um inversor novo injetar até 70\u00A0% da potência dos painéis. Desde 1 de janeiro de 2026, a lei permite-lhes cortar assim no máximo 3\u00A0% da produção anual. Ao meio-dia com sol, consuma mais a sua energia.",
            ),
            (
              'A partir de 2027, a injeção pode ser paga a preço de mercado',
              'A partir de 1 de janeiro de 2027, a sua empresa de eletricidade pode pagar o preço do momento em que injeta. Ao meio-dia, com sol, esse preço é muitas vezes baixo. Os sistemas pequenos mantêm um mínimo legal.',
            ),
            (
              'Verifique a sua tarifa noturna e do meio-dia',
              'Muitas empresas de eletricidade estão a acabar com a tarifa noturna barata. Algumas tornam agora o meio-dia mais barato. Veja a sua tabela de tarifas antes de pôr máquinas a trabalhar à noite.',
            ),
            (
              'Solar plug-in: até 600 W',
              'Os pequenos sistemas solares plug-in são permitidos até 600 watts. Informe o operador de rede antes de os ligar.',
            ),
            _umDeCadaVez,
            _bateriaContas,
            _secarComAlguem,
            // Switzerland weetjes editor, research of 27 November 2026:
            // sources in data/weetjes_bronnen.dart.
            (
              "Partilhar energia solar com vizinhos: menos 40\u00A0% de rede",
              "Desde 1 de janeiro de 2026 pode formar com vizinhos da mesma área de rede uma comunidade elétrica local (LEG). Pela energia solar partilhada paga menos 40\u00A0% de tarifa de rede, ou 20\u00A0% se tiver de passar por um transformador.",
            ),
            (
              "Pequenos sistemas: pelo menos 6 Rp por kWh",
              "Os sistemas abaixo de 30 kW recebem por lei pelo menos 6 Rp por kWh pela energia solar injetada. Se o preço de mercado for mais baixo, o operador de rede paga a diferença a cada trimestre.",
            ),
            (
              "Painéis muito inclinados: um bónus",
              "Os seus painéis têm pelo menos 75 graus de inclinação, como numa fachada? Então a Pronovo junta um bónus ao subsídio único: 400 CHF por kW se estiverem integrados na fachada, 200 CHF por kW se estiverem montados nela.",
            ),
            (
              "Subsídio único a partir de 2 kW",
              "O subsídio único da Pronovo é só para sistemas de pelo menos 2 kW num local fixo. Um pequeno painel plug-in não tem direito.",
            ),
            (
              "2027: energia e rede custam quase o mesmo",
              "Em 2027 uma casa típica paga cerca de 11,35 Rp por kWh pela energia e 10,94 Rp pela rede (mediana). A tarifa do seu município está em strompreis.elcom.admin.ch.",
            ),
            (
              "Tarifas de rede dinâmicas já são permitidas",
              "Desde 2026 o operador de rede pode cobrar uma tarifa de rede dinâmica que premeia o consumo quando a rede está calma. Se for a sua tarifa padrão, também tem de oferecer uma tarifa sem parte dinâmica.",
            ),
            (
              "Máquina de lavar: cerca de 10\u00A0% da sua eletricidade",
              "Uma máquina de lavar roupa gasta em média cerca de 10\u00A0% da eletricidade de uma casa. Escolha o programa eco a 20\u2060–\u206030 graus: demora mais, mas o programa rápido gasta muito mais eletricidade e água.",
            ),
            (
              "A máquina de lavar loiça ganha à lavagem à mão",
              "Uma máquina de lavar loiça moderna gasta metade da água e menos um quarto de eletricidade do que lavar a mesma loiça à mão. Ligue-a só quando estiver cheia e não passe a loiça por água antes.",
            ),
            (
              "A energia solar cobre quase 14\u00A0% do consumo",
              "Em 2025 os painéis solares na Suíça produziram 7948 GWh. São 13,7\u00A0% de toda a eletricidade consumida no país nesse ano.",
            ),
            (
              "Em abril a energia solar valia só 2,3 Rp",
              "Em abril de 2026 a energia solar valia no mercado, em média, só 2,3 Rp por kWh (sem IVA). A eletricidade da rede custa mais de dez vezes mais. Na primavera, consumir a sua compensa ainda mais.",
            ),
            (
              "Veja quanto sol recebe o seu telhado",
              "Em sonnendach.ch o Governo federal mostra para cada telhado quanta eletricidade e calor pode produzir. Há também uma versão para fachadas.",
            ),
            (
              "Um carro está parado 23 horas por dia",
              "Segundo a EnergieSchweiz, um carro está parado em média 23 horas por dia. Por isso há muitas vezes tempo para carregar um carro elétrico com sol.",
            ),
          ],
        Country.li => const [
            (
              'Pergunte quanto recebe pela eletricidade injetada',
              'Compare o que recebe pela eletricidade injetada com o preço da sua eletricidade. Se a eletricidade da rede custar mais, consumir a sua é o que mais poupa.',
            ),
            _umDeCadaVez,
            _bateriaContas,
            _secarComAlguem,
            (
              'A partir de 2027: conta o seu quarto de hora mais alto',
              'A partir de 1 de janeiro de 2027, a Liechtensteinische Kraftwerke (LKW) cobra 2,10 CHF por kW pelo seu quarto de hora mais alto do mês, mais 2,10 Rp por kWh das 17:00 às 22:00. Ligue os aparelhos um após o outro.',
            ),
            // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
            (
              'Injeção: o preço de bolsa de cada quarto de hora',
              'Na remuneração a preço de mercado da LKW, a eletricidade injetada recebe o preço de bolsa de cada quarto de hora, mas nunca menos de zero. Nas tardes de sol esse preço é muitas vezes baixo: consumir a sua compensa então mais.',
            ),
            (
              '303 horas com preço abaixo de zero',
              'Em 2025 o preço na bolsa de eletricidade esteve abaixo de zero durante 303 horas. Com tantos painéis solares, isso acontece cada vez mais. O mais baixo foi a 11 de maio entre as 13:00 e as 14:00.',
            ),
            (
              'A rede custa menos no verão',
              'Em 2027 a rede da LKW custa 6,70 Rp por kWh de 1 de abril a 30 de setembro. De outubro a março são 8,80 Rp por kWh (sem IVA).',
            ),
            (
              'LKWfree: a partir de 2027, um preço por quarto de hora',
              'A partir de 2027 a tarifa dinâmica LKWfree segue o preço de bolsa de cada quarto de hora, mais 1,40 Rp por kWh. Os preços de amanhã vê-os um dia antes.',
            ),
            (
              'Outra tarifa? Só a 1 de janeiro ou 1 de julho',
              'Na LKW só pode mudar de tarifa a 1 de janeiro ou 1 de julho. Avise com dois meses de antecedência: para 1 de julho, até ao fim de abril.',
            ),
            (
              'Painéis solares: 650 CHF por kWp do Estado',
              'Num telhado existente o Estado dá 650 CHF por kWp, ou seja 6500 CHF por 10 kWp. O município costuma juntar até ao mesmo valor. Pergunte no seu município.',
            ),
            (
              'Apoio? Primeiro a aprovação, depois começar',
              'Só comece os painéis solares ou a bomba de calor depois de o apoio estar aprovado. Se começar antes, perde o direito ao apoio.',
            ),
            (
              'Termoacumulador com bomba de calor: 750 CHF de apoio',
              'Para um termoacumulador com bomba de calor para água quente, o Estado dá 750 CHF. É apoiado um só termoacumulador por habitação.',
            ),
            (
              'Um em cada três edifícios produz energia solar',
              'No fim de 2025 o Liechtenstein tinha 3852 instalações solares, com 87,1 MWp no total. Assim, cerca de um terço dos edifícios produz a sua própria eletricidade solar.',
            ),
            (
              'Lave a 20 graus',
              'A roupa pouco suja fica bem lavada a 20 graus, diz a LKW. Isso poupa até 70\u00A0% de energia em relação a uma lavagem a 60 graus.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Solar plug-in: até 600 W',
              'Os pequenos sistemas solares plug-in são permitidos até 600 watts. Registe o seu na LKW. A LKW adapta o seu contador gratuitamente.',
            ),
          ],
        Country.lu => const [
            (
              'Injetar ou consumir?',
              'Veja quanto recebe pela eletricidade injetada e compare com o preço da sua eletricidade. Se a eletricidade da rede custar mais, consumir a sua é o que mais compensa.',
            ),
            _umDeCadaVez,
            _bateriaContas,
            _secarComAlguem,
            // Weetjes editor Luxembourg (27 November 2026): sources in
            // data/weetjes_bronnen.dart.
            (
              'Pagamento fixo para instalações a partir de 2027',
              'Se a sua instalação até 10 kWp começar a injetar na rede em 2027, o pagamento fixo é de 0,1293 euros por kWh. De 10 a 30 kWp é de 0,1215 euros.',
            ),
            (
              'Klimabonus ou pagamento fixo',
              'Se receber o Klimabonus para painéis solares novos, renuncia a um pagamento fixo pela eletricidade injetada na rede. O excedente pode, ainda assim, vendê-lo ao preço de mercado.',
            ),
            (
              'Klimabonus descontado na fatura',
              'A partir de 1 de janeiro de 2027, o Klimabonus para painéis solares novos, com ou sem bateria, pode ser descontado diretamente na fatura. A empresa tem de lhe passar o valor total como desconto.',
            ),
            (
              'Bateria doméstica: até 2.250 euros de Klimabonus',
              'Por uma bateria doméstica junto aos seus painéis solares recebe o Klimabonus. Tem de ter pelo menos 2 kWh; a partir de 9 kWh recebe o máximo de 2.250 euros.',
            ),
            (
              'Bomba de calor: Klimabonus maior até ao fim de junho de 2027',
              'Se encomendar uma bomba de calor para uma casa existente até 30 de junho de 2027, o Klimabonus é maior. A fatura tem então de ser emitida até 31 de dezembro de 2028.',
            ),
            (
              'O seu contador inteligente mede a cada quarto de hora',
              'O contador Smarty da Creos regista o seu consumo de eletricidade a cada quarto de hora. Tem uma entrada para um ecrã separado ou um sistema de casa inteligente.',
            ),
            (
              'Julho: seis vezes mais sol do que dezembro',
              'Segundo a MeteoLux, em julho o sol brilha em média cerca de seis vezes mais tempo do que em dezembro. Os seus painéis produzem, por isso, muito menos no inverno.',
            ),
            (
              'O sol é a maior fonte de eletricidade',
              'Em 2025, 34\u00A0% da eletricidade produzida no Luxemburgo veio do sol. Pela primeira vez, a solar ultrapassou a eólica.',
            ),
            (
              'Instalação antiga? Passe ao autoconsumo sem custos',
              'A sua instalação mais antiga injeta toda a eletricidade na rede? Pode passar a usá-la sem custos extra. Para isso, contacte o seu operador de rede.',
            ),
            (
              'Máquina de secar: escolha «pronto a passar»',
              'O programa «pronto a passar» gasta menos energia do que «pronto a arrumar». Ainda melhor: seque a roupa ao ar livre e centrifugue-a bem antes.',
            ),
            (
              'Apoio ao preço da eletricidade também em 2027',
              'O Governo acordou continuar a pagar 4 cêntimos por kWh (com IVA) do seu preço da eletricidade em 2027. Aplica-se a casas que consomem menos de 25.000 kWh por ano.',
            ),
            (
              'Custos de rede: atenção à potência',
              'Desde 1 de janeiro de 2025, cada casa tem uma potência de referência. Se usar mais eletricidade ao mesmo tempo, essa parte a mais custa mais por kWh. Para a maioria das casas, por agora faz pouca diferença. Ajuda ligar os aparelhos um a seguir ao outro.',
            ),
          ],
        Country.gb => const [
            (
              'Consumir a sua energia solar vale mais do que exportá-la',
              'Cada unidade (kWh) que consome poupa cerca de 33p com o teto de preços de janeiro⁠–⁠março de 2027. A maioria das tarifas de exportação paga entre 3p e 15p por unidade.',
            ),
            (
              'Veja quanto paga a sua tarifa de exportação',
              'Os grandes comercializadores têm de lhe pagar mais de 0p por cada unidade que exporta. Alguns pagam só cerca de 3p; as tarifas para os próprios clientes pagam muitas vezes 12p a 15p. O seu comercializador de exportação não tem de ser o seu comercializador de eletricidade.',
            ),
            (
              'Feed-in Tariff antiga? Cada unidade que consome conta',
              'Com uma Feed-in Tariff antiga e sem contador de exportação, a sua exportação conta normalmente como metade do que os painéis produzem. Consumir mais em casa não reduz esse pagamento.',
            ),
            (
              'O solar plug-in é permitido desde 27 de agosto de 2026',
              'Em Inglaterra, na Escócia e no País de Gales pode usar um kit plug-in aprovado de até 800 W por casa. Compre um kit completo. Na Irlanda do Norte ainda não é permitido.',
            ),
            (
              'Sem IVA na eletricidade até 31 de março de 2027',
              'Não há IVA na eletricidade doméstica de 1 de outubro de 2026 a 31 de março de 2027. Painéis solares e baterias colocados por um instalador também têm IVA de 0\u00A0% até lá.',
            ),
            (
              'Irlanda do Norte: consumir é o que mais compensa',
              'A Power NI cobra cerca de 34p por unidade com IVA desde julho de 2026. Pela exportação paga 11,88p por unidade de 1 de outubro de 2026 a 30 de setembro de 2027, uma vez por ano.',
            ),
            (
              'Carro elétrico: o carregador pode começar mais tarde',
              'Os novos carregadores de casa evitam por defeito as horas de maior procura nos dias úteis. Pode mudar isso. Também podem começar até meia hora mais tarde do que o definido. O carregamento pode começar depois da hora indicada.',
            ),
            (
              'Use a máquina de secar só com alguém em casa',
              'Os bombeiros da Cornualha aconselham a nunca deixar a máquina de lavar roupa ou de secar a funcionar de noite ou sem vigilância. Os bombeiros de Londres aconselham a limpar o filtro da máquina de secar depois de cada utilização.',
            ),
            (
              'Máquina de secar com bomba de calor? Veja a recolha',
              'Os bombeiros de Londres pedem para deixar de usar certas máquinas de secar com bomba de calor da Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona e Montpellier. Verifique a sua e mande-a modificar.',
            ),
            // GB weetjes editor (27 November 2026): ten sourced facts,
            // see weetjes_bronnen.dart.
            (
              'Economy 7: as horas baratas costumam ser à noite',
              'Com o Economy 7 tem sete horas mais baratas todas as noites, normalmente das 00:00 às 07:00. As horas exatas dependem do comercializador e do contador. Veja a sua fatura.',
            ),
            (
              'A eletricidade é mais cara ao início da noite',
              'No mercado grossista, a eletricidade costuma ser mais cara na ponta da noite e mais barata de madrugada. A Ofgem indica das 16:00 às 19:00 como ponta da noite.',
            ),
            (
              'Receba por gastar menos nas horas de ponta',
              'Com o Demand Flexibility Service da NESO, que gere o sistema elétrico, o seu comercializador pode recompensá-lo se gastar menos eletricidade nas horas de ponta. Precisa de um contador inteligente. Não participar não custa nada.',
            ),
            (
              'Quão limpa é a sua eletricidade? Veja dias antes',
              'A NESO prevê para cada região da Grã-Bretanha quão limpa é a eletricidade, com mais de quatro dias de antecedência, em carbonintensity.org.uk. Ligue as máquinas quando a eletricidade estiver mais limpa.',
            ),
            (
              'Início diferido: no máximo um dia antes',
              'Por lei, o início diferido de uma máquina de lavar roupa, máquina de lavar e secar ou máquina de lavar loiça nova não pode ser programado com mais de um dia. Programe-o, portanto, no máximo na véspera das horas de sol.',
            ),
            (
              'Painéis plug-in em Inglaterra: não em madeira',
              'Sem licença de construção, um kit solar plug-in em Inglaterra não pode ser fixado numa parede, varanda, vedação ou portão de madeira, nem num revestimento de madeira. Escolha um sítio que não seja de madeira.',
            ),
            (
              'Sem imposto sobre o rendimento na energia solar vendida',
              'Não paga imposto sobre o rendimento pela eletricidade que vende dos painéis da sua casa. Condição: não pretender produzir muito mais do que a sua casa consome.',
            ),
            (
              'Shetland: maio tem mais sol do que junho',
              'Em Lerwick, nas Shetland, o sol brilha em média cerca de 192 horas em maio, mais do que em junho (148 horas). Em dezembro são só cerca de 21 horas.',
            ),
            (
              'Irlanda do Norte: o Economy 7 muda com a hora',
              'Na Power NI as sete horas baratas vão das 01:00 às 08:00 no horário de inverno e das 02:00 às 09:00 no horário de verão. Mudam quando a hora muda.',
            ),
            (
              'Irlanda do Norte: maio é o mês com mais sol',
              'Na Irlanda do Norte o sol brilha mais em maio e menos em dezembro. Julho e agosto têm muitas vezes menos sol do que se pensa, com mais nuvens e vento de oeste.',
            ),
          ],
        Country.fr => const [
            (
              'A sua energia solar vale cerca de 0,19 € por kWh',
              'A eletricidade da rede custa cerca de 0,20 € por kWh (tarif Bleu Base desde 1 de agosto de 2026). Os novos sistemas (desde 5 de junho de 2026) recebem apenas 0,011 € por cada kWh enviado para a rede.',
            ),
            (
              'Acabou o prémio solar para novos sistemas',
              'Desde 5 de junho de 2026, os novos sistemas já não recebem a «prime à l’autoconsommation», e o pagamento da injeção desceu para 0,011 € por kWh. Os contratos mais antigos mantêm a sua tarifa durante 20 anos.',
            ),
            (
              'As horas baratas estão a passar para a tarde',
              'A Enedis está a passar parte das «heures creuses» para a tarde, conforme a estação do ano. Veja a sua fatura: as suas horas podem ter mudado.',
            ),
            (
              'Kit solar plug-in: informe primeiro a Enedis',
              'Um kit solar plug-and-play tem de ser declarado à Enedis com o acordo gratuito CACSI. A eletricidade que envia para a rede não é paga. Por isso, ponha as máquinas a trabalhar enquanto o kit produz.',
            ),
            (
              'Tempo: guarde o sol para os dias vermelhos',
              'Com a opção Tempo, a eletricidade em horas de ponta nos 22 dias vermelhos custa mais de 0,70 € por kWh. Num dia vermelho, use as máquinas com energia solar ou nas horas baratas (cerca de 0,16 € por kWh), ou espere por um dia azul.',
            ),
            (
              'Use a máquina de secar só quando estiver em casa',
              'Um bombeiro aconselha a não usar a máquina de secar quando está fora ou a dormir. Limpe o filtro de cotão depois de cada utilização. Todas as casas precisam de um detetor de fumo.',
            ),
            // French weetjes editor (research of 27 November 2026).
            (
              'Painéis no telhado? Primeiro a câmara',
              'Para pôr painéis solares num telhado, entregue primeiro uma «déclaration préalable» na mairie. Com o processo completo, a câmara tem 1 mês para responder. Sem resposta a tempo, em geral é um sim.',
            ),
            (
              'IVA de 5,5\u00A0% em pequenos sistemas solares',
              'Painéis até 9 kW numa habitação têm IVA de 5,5\u00A0% em vez de 20\u00A0%. O instalador deve ser certificado e a eletricidade usada no local. Uma bateria não está incluída.',
            ),
            (
              'Até 3 kWp: sem impostos sobre a eletricidade vendida',
              'O dinheiro da eletricidade de um sistema até 3 kWp está isento de imposto sobre o rendimento e de contribuições sociais. Vale para vender tudo ou só o excedente, se o sistema não for para o seu trabalho.',
            ),
            (
              'Tempo: a cor de amanhã às 10:30',
              'Todos os dias às 10:30, a RTE publica a cor Tempo do dia seguinte. Assim sabe a tempo se é melhor pôr a máquina de lavar hoje ou amanhã.',
            ),
            (
              '24 e 31 de dezembro nunca são vermelhos',
              'Desde 1 de novembro de 2026, 24 e 31 de dezembro já não podem ser dias Tempo vermelhos. Ainda podem ser azuis ou brancos.',
            ),
            (
              'Sempre pelo menos 5 horas baratas à noite',
              'Mesmo com horas baratas à tarde, mantém pelo menos 5 horas baratas seguidas à noite, entre as 23:00 e as 07:00.',
            ),
            (
              'Termoacumulador com temporizador? Acerte-o à mão',
              'Um termoacumulador ligado ao contador segue sozinho as novas horas baratas. Se usa um temporizador manual, lembre-se de o mudar quando as suas horas mudarem.',
            ),
            (
              'A tarifa regulada muda em fevereiro e agosto',
              'A tarifa Bleu muda duas vezes por ano, em fevereiro e em agosto. Veja então se deslocar o consumo ainda poupa o mesmo.',
            ),
            (
              'Ao meio-dia a eletricidade às vezes custa menos que nada',
              'Em 2025, o preço grossista foi negativo durante 513 horas, sobretudo ao meio-dia de abril a agosto. Com um preço fixo, não vê isso na sua fatura.',
            ),
            (
              'O sul tem quase o dobro do sol',
              'Brest e Rouen têm cerca de 1500 horas de sol por ano, Marselha cerca de 2800. Quanto mais a sul vive, mais eletricidade os seus painéis produzem.',
            ),
            (
              'EcoWatt: a meteorologia da eletricidade',
              'O EcoWatt, da RTE e da ADEME, mostra quão carregada está a rede. Verde: sem alerta. Laranja: a rede está apertada. Vermelho: muito apertada, e haverá cortes se o consumo não baixar.',
            ),
            (
              'Bateria em casa: raramente compensa em França',
              'Segundo o photovoltaique.info, uma bateria para a sua própria eletricidade solar raramente compensa em França, porque custa muito. Ponha antes os aparelhos a funcionar ao sol.',
            ),
          ],
        Country.dk => const [
            (
              'Consumir a sua energia solar ainda compensa mais do que vendê-la',
              'O excedente é pago ao preço de mercado horário, muitas vezes só cerca de 20 øre por kWh ao meio-dia na primavera. Comprar eletricidade custa muito mais, porque se somam as tarifas de rede e o IVA.',
            ),
            (
              'Evite as 17:00⁠–⁠21:00 no inverno',
              'De 1 de outubro a 31 de março, a maioria dos operadores de rede cobra a tarifa mais alta das 17:00 às 21:00. Na Radius, no inverno de 2026\u2060–\u206027, são cerca de 100 øre por kWh, contra cerca de 11 øre à noite.',
            ),
            (
              'O imposto sobre a eletricidade é quase zero em 2026 e 2027',
              'A elafgift é cerca de 1 øre por kWh de 1 de janeiro de 2026 a 31 de dezembro de 2027. Antes era cerca de 90 øre. A eletricidade está mais barata, por isso passar o consumo para as horas de sol poupa um pouco menos.',
            ),
            (
              'Painéis de varanda: não numa tomada normal',
              'Na Dinamarca, os painéis solares não podem ser ligados através de uma ficha e tomada comuns. Os painéis de varanda só são permitidos se um eletricista autorizado os ligar como um sistema normal.',
            ),
            (
              'Máquina de secar: detetor de fumo e filtro limpo',
              'Segundo a Bolius, um detetor de fumo a funcionar pode salvar vidas num incêndio: teste-o com regularidade. Limpe o filtro de cotão da máquina de secar depois de cada utilização.',
            ),
            (
              'A tarifa de rede muda ao longo do dia',
              'Segundo a Forbrugerrådet Tænk, a tarifa de rede muda ao longo do dia, com preço fixo ou variável. No inverno costuma ser mais alta das 17:00 às 21:00. Passe o que puder para as horas mais baratas.',
            ),
            // Denmark weetjes editor (27 November 2026): researched facts with official sources.
            (
              'Não desligue o congelador nas horas caras',
              'A agência dinamarquesa de energia diz: não desligue o congelador para poupar umas coroas. Os alimentos conservam-se pior, e depois o congelador gasta mais eletricidade para voltar a arrefecer.',
            ),
            (
              'Um programa eco longo gasta menos',
              'Um programa curto da máquina de lavar loiça gasta muitas vezes mais energia do que um programa eco longo, diz a Sparenergi. Escolha eco e deixe-o funcionar com calma ao sol.',
            ),
            (
              'O início diferido quase não custa nada',
              'Uma máquina de lavar à espera da hora de início gasta só alguns watts, diz a Sparenergi. Começar mais tarde compensa mesmo com preço fixo por kWh: o transporte da eletricidade é mais barato à noite.',
            ),
            (
              'Mais sol à volta do Kattegat e em Bornholm',
              'Na Dinamarca o sol brilha em média cerca de 1669 horas por ano (1991–2020). A região do Kattegat e Bornholm têm mais sol, o centro da Jutlândia menos.',
            ),
            (
              'Em junho cinco vezes mais sol do que em dezembro',
              'Normalmente o sol brilha cerca de 227 horas em junho e só cerca de 43 horas em dezembro (DMI, 1991–2020). No inverno os painéis produzem por isso muito menos.',
            ),
            (
              'Os painéis também funcionam sem sol visível',
              'A Dinamarca não é o país com mais horas de sol. Mesmo assim, a energia solar funciona bem lá, diz a Energistyrelsen: o sol não precisa de estar visível para os painéis produzirem.',
            ),
            (
              'O primeiro parque eólico no mar do mundo',
              'O primeiro parque eólico no mar do mundo é dinamarquês: Vindeby, ao largo de Lolland, de 1991. Hoje mais de 40\u00A0% da eletricidade dinamarquesa vem do vento.',
            ),
            (
              'Cerca de 175\u00A0000 instalações solares',
              'A 30 de setembro de 2026, a Dinamarca tinha 175\u00A0455 instalações solares ligadas à rede, no total cerca de 5468\u00A0MW.',
            ),
            (
              'Um em cada quatro carros é elétrico',
              'No fim de outubro de 2026, a Dinamarca tinha 741\u00A0200 carros elétricos: 24,9\u00A0% de todos os carros. Quase 9 em cada 10 são de famílias.',
            ),
            (
              'Carro numa tomada: no máximo 6\u00A0A',
              'Uma tomada dinamarquesa normal só aguenta 6\u00A0A durante muito tempo, diz a Sikkerhedsstyrelsen. Melhor: um circuito de carga com diferencial próprio, instalado por um eletricista autorizado (Bolius).',
            ),
            (
              'Dedução pela instalação de painéis ou bomba de calor',
              'A mão de obra para painéis solares (também com bateria) ou uma bomba de calor conta para o håndværkerfradrag: até 9200\u00A0kr. por pessoa em 2027 (9000\u00A0kr. em 2026). O material não conta, e não pague em dinheiro.',
            ),
            (
              'Vender eletricidade solar: isento até 7000\u00A0kr.',
              'A eletricidade dos seus painéis que usa em casa é isenta de imposto. Se vender mais de 7000\u00A0kr. por ano, em regra 60\u00A0% da parte acima conta como rendimento (Skattestyrelsen).',
            ),
          ],
        Country.world => const [
            (
              'Consumir a sua energia solar compensa muitas vezes mais',
              'Veja quanto recebe pela eletricidade que injeta e quanto paga pela eletricidade da rede. Comprar custa mais? Então use a sua própria energia quando houver sol.',
            ),
            (
              'As regras variam de país para país',
              'Compensação (net metering), pagamento da injeção, painéis plug-in e tarifas de rede variam por país e às vezes por região. Pergunte ao operador de rede ou ao comercializador de energia o que se aplica a si.',
            ),
            (
              'Painéis plug-in: veja primeiro as regras',
              'Em alguns países pode ligar painéis pequenos a uma tomada. Noutros, só um eletricista os pode ligar.',
            ),
            (
              'Máquina de secar: só quando estiver em casa',
              'Use a máquina de secar só quando houver alguém acordado em casa. Limpe o filtro de cotão depois de cada utilização. Tenha um detetor de fumo a funcionar.',
            ),
            (
              'A previsão pode ser menos precisa aqui',
              'Aqui a previsão vem de um modelo meteorológico, não de medições próximas. Uma nuvem pode chegar mais cedo ou mais tarde do que o modelo mostra. Olhe também para o céu.',
            ),
            // World weetjes of 27 November 2026 (world weetjes editor),
            // sources in weetjes_bronnen.dart.
            (
              'Hemisfério sul: verão por volta de dezembro',
              'Vive a sul do equador? Aí o verão chega por volta de dezembro e o inverno por volta de junho. Os meses mais soalheiros calham perto do Ano Novo.',
            ),
            (
              'Em janeiro a Terra está mais perto do sol',
              'Mesmo assim, no norte é inverno. As estações vêm da inclinação da Terra, não da distância ao sol.',
            ),
            (
              'O meio-dia solar muda ao longo do ano',
              'O momento em que o sol está mais alto chama-se meio-dia solar. Desloca-se ao longo do ano, por isso não calha todos os dias à mesma hora do relógio.',
            ),
            (
              'Os painéis solares gostam do frio',
              'As células solares funcionam em geral melhor a temperaturas baixas. Um dia de sol e fresco é bom para os seus painéis.',
            ),
            (
              'Lavar roupa: quase toda a energia aquece água',
              'Cerca de 90\u00A0% da energia de uma máquina de lavar roupa serve para aquecer água. Uma lavagem mais fria gasta muito menos eletricidade.',
            ),
            (
              'Máquina de lavar loiça: cheia e sem pré-lavagem',
              'Uma máquina de lavar loiça gasta mais ou menos a mesma eletricidade e água meio cheia ou cheia. Passar por água antes gasta mais água e energia: basta tirar os restos.',
            ),
            (
              'Máquina de secar com bomba de calor: muito menos consumo',
              'Uma máquina de secar com bomba de calor usa cerca de 70\u00A0% menos energia do que uma máquina de secar comum.',
            ),
            (
              'A primeira célula solar prática é de 1954',
              'Investigadores da Bell Telephone nos Estados Unidos criaram em 1954 a primeira célula solar realmente útil. Os seus painéis partem daí.',
            ),
            (
              'Em 2025 o solar ultrapassou o eólico',
              'Em 2025 os painéis solares produziram pela primeira vez no mundo mais eletricidade do que as eólicas: 2778 TWh, mais 30\u00A0% do que em 2024.',
            ),
            (
              'Quase em todo o lado 3 a 5 kWh por dia',
              '93\u00A0% das pessoas vivem num país onde 1 kWp de painéis dá em média 3 a 5 kWh por dia. Nos países com muito sol, a produção varia muitas vezes pouco ao longo do ano.',
            ),
            (
              'Espanha: o fim de semana inteiro é vazio',
              'Com a tarifa espanhola 2.0TD, sábado, domingo e feriados nacionais de data fixa são horas de vazio o dia todo. Nos dias úteis a eletricidade é mais cara das 10:00 às 14:00 e das 18:00 às 22:00 (Ceuta e Melilla: uma hora depois).',
            ),
            (
              'Ontário: eletricidade muito barata à noite',
              'Com a tarifa Ultra-Low Overnight no Ontário (Canadá), a eletricidade custa 3,7 cêntimos por kWh todas as noites das 23:00 às 07:00. Nos dias úteis das 16:00 às 21:00 custa 37,7 cêntimos. Preços em cêntimos canadianos, fixados pela OEB a partir de 1 de novembro de 2026.',
            ),
            (
              'Estados Unidos: acabou o crédito fiscal solar',
              'Nos Estados Unidos, o crédito fiscal federal de 30\u00A0% não se aplica a painéis solares nem a baterias domésticas postos em serviço depois de 31 de dezembro de 2025.',
            ),
            (
              'Eclipse total do sol a 2 de agosto de 2027',
              'A 2 de agosto de 2027 o sol fica totalmente tapado até 6 minutos e 23 segundos, entre outros em Marrocos, Espanha, Egito e Arábia Saudita. Os seus painéis produzem então muito menos durante um bocado.',
            ),
          ],
      };

  @override
  String get hulpMelding => 'A notificação não chega?';
  @override
  String get hulpIntro =>
      'O Android limita as apps que não abre há algum tempo. '
      'Assim as notificações continuam a chegar:';
  @override
  String get hulpAlleTelefoons => 'Todos os telemóveis';
  @override
  List<String> get hulpAlleStappen => const [
        'Abra o SunMoment de vez em quando — assim a app fica «ativa» para o Android.',
        'Definições → Aplicações → SunMoment → Bateria → escolha «Sem restrições», ou desative «Pausar atividade da app se não for utilizada».',
        'Verifique se as notificações estão ligadas: Definições → Aplicações → SunMoment → Notificações.',
      ];
  @override
  List<String> get hulpSamsung => const [
        'Definições → Bateria → Limites de utilização em segundo plano → retire o SunMoment de «Aplicações em suspensão» e «Aplicações em suspensão profunda».',
      ];
  @override
  List<String> get hulpXiaomi => const [
        'Definições → Aplicações → SunMoment → Poupança de bateria → «Sem restrições».',
        'Ative o «Arranque automático» para o SunMoment.',
      ];
  @override
  List<String> get hulpOnePlus => const [
        'Definições → Bateria → Avançadas → desative a otimização para o SunMoment.',
        'Ative o «Arranque automático» para o SunMoment.',
      ];
  @override
  String get hulpSlot =>
      'Continua sem notificação? Então abra a app: vê sempre o plano mais recente.';
  @override
  String get grpPlaats => 'Localização';
  @override
  String get grpDak => "Painéis e bateria";
  @override
  String get grpApparaten => 'Aparelhos';
  @override
  String get grpHulp => 'Ajuda e informação';
  @override
  String get gekochtKort => 'Comprado';
  @override
  String get gratisHierKort => 'Grátis neste telemóvel';
  @override
  String get gratisHier =>
      'O Google Play não pode vender esta app no seu telemóvel, por isso aqui é tudo grátis.';
  @override
  String get geenApparatenKort => 'Ainda sem aparelhos';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Desligadas'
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
      'Quanto tempo demora o programa que costuma escolher? (aparece no visor)';
  @override
  String get programmaDuurEco =>
      'Um programa eco dura muitas vezes 3 a 4\u00A0horas.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'Já não há horas de sol ${isToday ? 'hoje' : 'amanhã'} para: $names.';
  @override
  String get timerStapVraag =>
      "Em que passos avança o seu temporizador?";
  @override
  String timerStapHint(String uur) =>
      "Primeiro meias horas e depois horas inteiras? Escolha «$uur».";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Acima de $grens o temporizador desta máquina avança de hora a hora. Nos passos, escolha «$uur».";
  @override
  String timerMerkStapVan(String uren) =>
      "O temporizador desta máquina avança em passos de $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "O máximo varia com o modelo.";
  @override
  String get timerLetOpKop =>
      "A máquina faz outra coisa?";
  @override
  String get timerLetOpStart =>
      "A contagem não começa? Veja se a porta está bem fechada e se premiu iniciar.";
  @override
  String get timerLetOpMeteen =>
      "Começa logo? O tempo escolhido é mais curto do que o programa. Escolha um tempo mais longo.";
  @override
  String get timerLetOpUit =>
      "Desligou a máquina ou faltou a luz? O temporizador perde-se muitas vezes. Programe-o de novo.";
  @override
  String get timerLetOpSlot =>
      "Os botões não respondem? Talvez o bloqueio para crianças esteja ligado. Muitas vezes desliga-se mantendo premido durante alguns segundos o botão do cadeado.";
  @override
  String get timerLetOpWasmiddel =>
      "A roupa tem de esperar muito? É melhor detergente em pó do que líquido.";
  @override
  String get accuVeilig =>
      "Carregue a bateria de uma bicicleta, trotinete ou scooter só quando houver alguém acordado em casa. Desligue-a da tomada quando estiver cheia.";
  @override
  String get voorbeeldAirco =>
      "AC portátil";
  @override
  String get voorbeeldBroodbakmachine =>
      "Máquina de pão";
  @override
  String get voorbeeldStep =>
      "Trotinete elétrica";
  @override
  String get voorbeeldScooter =>
      "Scooter elétrica";
  @override
  String get voorbeeldSlowcooker =>
      "Panela lenta";
  @override
  String get voorbeeldWasDroog =>
      "Máq. lavar e secar";
  @override
  String get timerMerkStopUit =>
      "Quer cancelar? Desligue a máquina.";
  @override
  String get timerMerkStopNul =>
      "Quer cancelar? Prima o botão do temporizador até não aparecer nenhum tempo.";
  @override
  String get timerMerkStopPauze =>
      "Quer cancelar? Prima primeiro início/pausa e depois ponha o tempo a zero.";
  @override
  String get timerMerkStopStart =>
      "Quer cancelar? Mantenha o botão de início premido alguns segundos.";
  @override
  String get timerMerkStopTimer =>
      "Quer cancelar? Mantenha o botão do temporizador premido alguns segundos.";
  @override
  String get timerMerkStopProgramma =>
      "Quer cancelar? Escolha outro programa.";
  @override
  String get timerMerkStopMeteen =>
      "Se depois premir mais uma vez o botão do temporizador, o programa começa logo.";
  @override
  String get timerMerkStroomWeg =>
      "Faltou a luz ou a ficha foi desligada? O temporizador perdeu-se. Programe-o de novo.";
  @override
  String get timerMerkStroomKlok =>
      "Faltou a luz? Acerte de novo o relógio e o temporizador.";
  @override
  String get timerMerkStroomBlijft =>
      "O relógio continua a funcionar quando falta a luz.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Não ponha um relógio programador nem outro interruptor entre a tomada e esta máquina. O manual proíbe-o.";
  @override
  String get timerMerkTeKort =>
      "O tempo é mais curto do que o programa? Então começa logo.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: com passos de $stap no temporizador, não cabe nas horas de sol. Pode ligar o aparelho à mão ${_as(tijd)}.";
  @override
  String get timerMerkVensterStart =>
      "Escolhe no relógio só uma hora de início. Copie a da app.";
  @override
  String get timerMerkVensterUren =>
      "Escolhe no relógio uma hora de início e depois um número de horas. Conte as horas do início ao fim na app.";
  @override
  String get timerMerkStopKnop =>
      "Quer cancelar? Prima mais uma vez o botão do temporizador.";
  @override
  String get timerMerkSlotOpen =>
      "O carregador está bloqueado? Então o carregamento não começa. Desbloqueie-o primeiro.";
  @override
  String get timerMerkLaadklep =>
      "Ligue o cabo e tranque o carro. Depois prima, no prazo de um minuto, o botão na tampa de carregamento. Só então o carro espera.";
  @override
  String get timerMerkVenster =>
      "Escolhe no relógio uma hora de início e uma hora de fim. Copie as da app.";
  @override
  String get timerLetOpSchakelklok =>
      "Não ligue a máquina de lavar roupa, a de secar ou a de lavar loiça a um relógio programador ou a uma tomada inteligente. Muitos fabricantes proíbem-no. Use o temporizador da própria máquina.";
  @override
  String timerMerkFout(String modellen) =>
      "Tem a $modellen, fabricada de agosto a novembro de 2024? Por uma avaria pode começar logo. O fabricante repara-a de graça.";
  @override
  String get timerMerkStap10 =>
      "Esta máquina ajusta-se em passos de dez minutos.";
  @override
  String get timerMerkEenSchema =>
      "O seu carregador também tem um horário? Ative só um deles, senão o carro pode não carregar.";
  @override
  String get apparaatRijstkoker =>
      "Panela de arroz";
  @override
  String get apparaatAirco =>
      "Ar condicionado";
  @override
  String get timerMerkAlle =>
      "Tudo";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h h';
    return h == 0 ? '½ h' : '$h½ h';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Teste: falta $days dia', other: 'Teste: faltam $days dias')
      : 'O seu período de teste está quase a terminar';
  @override
  String get ongedaanMaken => 'Anular';
  @override
  String get apparatenKiezen => 'Escolher aparelhos';
  @override
  String get kiesMinstensEen => 'Escolha pelo menos um aparelho.';
  @override
  String get apparaatWeg => 'Aparelho removido.';
  @override
  String get naamNodig => 'Preencha primeiro um nome';
  @override
  String get prijzenWissen => 'Apagar preços';
  @override
  String get ogBatterijPerDag => 'Bateria por dia';
  @override
  String get nachtMagWel => 'À noite está bem';
  @override
  String get faqNietGevonden => 'Nenhuma pergunta encontrada.';
  @override
  String get faqZoeken => 'Pesquisar nas perguntas';
  @override
  String get accuInvullen => 'Preencher bateria doméstica';
  @override
  String get feedbackEerstBericht => 'Escreva primeiro a sua mensagem';
  @override
  String get widgetHandmatig =>
      'Não funciona? Toque sem soltar no ecrã principal e escolha Widgets → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Não antes ${_das(tijd)}: a notificação da noite é sobre amanhã.';
  @override
  String get huisNietBijgewerkt =>
      'Ainda não atualizado. Tente novamente mais tarde.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Sem ligação à internet. Os dados da família serão atualizados assim que houver ligação de novo.';
  @override
  String get aiSyncHalf =>
      'O que os outros da família fizeram já chegou. O que este telemóvel fez segue da próxima vez.';
  @override
  String get aiWachttijdVoorbij =>
      'O tempo de espera terminou. Tente novamente agora.';
  @override
  String get aiNieuweCodeLater =>
      'Os outros telemóveis ficam a saber assim que houver ligação de novo.';
  @override
  String get huisNuBijwerken => 'Atualizar agora';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Cópia de segurança automática';
  @override
  String get backupUitleg =>
      'A app guarda sozinha uma cópia dos seus dados numa pasta que escolhe, por exemplo Documentos ou o cartão SD. Faz isso quando abre a app: uma vez por semana e, depois de uma alteração, no máximo uma vez por dia. Ficam as 2 cópias mais recentes. Antes de abrir um ficheiro, a app também guarda lá uma cópia. Essa fica até a apagar. Não precisa de conta e a app não nos envia nada. A pasta está só neste telemóvel? Então perde a cópia se o telemóvel se perder ou avariar. Escolha por isso de preferência o cartão SD, ou copie os ficheiros de vez em quando para outro sítio.';
  @override
  String backupMap(String map) => 'Pasta: $map';
  @override
  String backupLaatste(String datum) => 'Última cópia: $datum';
  @override
  String get backupNogGeen =>
      'Ainda sem cópia.';
  @override
  String get backupNu =>
      'Fazer uma cópia agora';
  @override
  String get backupAndereMap =>
      'Escolher outra pasta';
  @override
  String get backupGeenToegang =>
      'A app já não consegue aceder à pasta. Escolha a pasta de novo.';
  @override
  String get backupMislukt =>
      'A última cópia não resultou. A app volta a tentar mais tarde.';
  @override
  String get backupNietNodig =>
      "Não foi feita uma nova cópia de segurança agora. A última continua na sua pasta.";
  @override
  String get backupNuNiet =>
      "Não foi feita nenhuma cópia de segurança agora. Tente novamente mais tarde.";
  @override
  String get backupTerugzetten =>
      'Repor? Toque em «$verhuisOpenen» e escolha o ficheiro mais recente dessa pasta.';
  @override
  String get backupIphone =>
      'No iPhone ou iPad, os seus dados estão na cópia de segurança do próprio aparelho (iCloud ou o computador), se a tiver ligada.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Afinal hoje há alguém em casa"
      : "Afinal amanhã há alguém em casa";
  @override
  String nogEenWas(String van, String tot) =>
      "Tem outra máquina de roupa para lavar? Ligue-a entre ${_a(van)} e ${_a(tot)} e também funciona sobretudo com sol.";
  @override
  String nogTeKomen(String kwh) => "Ainda por vir: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Também serve: ligar ${_as(tijd)}";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Uma tradução melhor? Diga-nos';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Um kWh que usa em casa vale cerca de $bedrag mais do que um kWh que injeta na rede.";
  @override
  String get regelWaardeSchatting =>
      "É uma estimativa prudente. Calculámo-la nós próprios com a fonte abaixo.";
  @override
  String regelTotEnMet(String datum) =>
      "Válido até $datum, inclusive";
  @override
  String get regelAlleenOnderzoek =>
      "Não encontrámos uma fonte oficial. Isto vem da nossa própria pesquisa.";
  @override
  String get regelSalderenUitleg =>
      "Pode descontar a eletricidade que injeta na rede da eletricidade que tira da rede.";
  @override
  String get regelIedereenSaldeert =>
      "Aqui, todos os que têm painéis solares têm compensação.";
  @override
  String get regelPiekKwartier =>
      "Uma parte dos custos de rede depende do quarto de hora com o seu consumo mais alto do mês. Muitos aparelhos grandes ao mesmo tempo encarecem-na.";
  @override
  String get regelPiekVermogen =>
      "Usa mais eletricidade de uma vez do que a sua potência de referência? Então essa parte extra custa mais por kWh. Para a maioria das casas, por agora isto muda pouco.";
  @override
  String regelStekkerTot(int watts) =>
      "Um kit de painéis plug-in pode fornecer no máximo $watts watts no total.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Só para quem ainda tem o regime antigo: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "A compensação acabou";
  @override
  String get regelFeitSalderen =>
      "Já não há compensação. Paga imposto sobre a energia e IVA sobre toda a eletricidade que tira da rede. A eletricidade que injeta já não é descontada.";
  @override
  String get regelFeitMinimumTitel =>
      "Pagamento mínimo pela eletricidade injetada";
  @override
  String get regelFeitMinimum =>
      "Tem um só comercializador para consumo e injeção, e uma ligação doméstica normal? Então recebe pela eletricidade injetada pelo menos metade do preço que acordou pela eletricidade (sem imposto sobre a energia nem IVA). Esta regra aplica-se em 2027, 2028 e 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Custos de injeção";
  @override
  String get regelFeitKosten =>
      "O seu comercializador cobra custos pela eletricidade que injeta na rede? A partir de 2027, esses custos aparecem por kWh na sua fatura. O seu contrato diz como o comercializador os calcula.";
  @override
  String get regelFeitBatterijTitel =>
      "Imposto sobre a energia a dobrar com bateria";
  @override
  String get regelFeitBatterij =>
      "Tem uma bateria doméstica? A partir de 2027, o seu comercializador pode evitar que pague duas vezes o imposto sobre a energia pela eletricidade que guarda e volta a injetar na rede. A lei não obriga o comercializador a fazê-lo. Pergunte ao seu comercializador.";
  @override
  String get regelFeitTijdTitel =>
      "Tarifário com preços por hora";
  @override
  String get regelFeitTijd =>
      "Os grandes comercializadores têm de lhe oferecer um tarifário cujo preço muda com a hora do dia, se tiver um contador inteligente. Peça-o ao seu comercializador.";
  @override
  String get regelFeitOverschotTitel =>
      "Excedente compensado todos os meses";
  @override
  String get regelFeitOverschot =>
      "Com a compensação simplificada, a energia que injeta é compensada todos os meses e nunca vale mais do que a energia que tira da rede nesse mês. O que sobra perde-se.";
  @override
  String get regelFeitNegatiefTitel =>
      "Sem pagamento com preços negativos";
  @override
  String get regelFeitNegatief =>
      "Os painéis solares mais recentes podem não receber pagamento pela energia injetada enquanto o preço de mercado estiver abaixo de zero. Use a sua própria energia solar nesses momentos, por exemplo para a máquina de lavar.";
  @override
  String get regelFeitExportgrensTitel =>
      "No máximo 60\u00A0% injetado na rede";
  @override
  String get regelFeitExportgrens =>
      "Até ser instalado um contador inteligente, painéis anteriores a 2027 com tarifa de venda à rede podem ficar limitados a injetar 60\u00A0% da sua potência. O resto perde-se: a meio do dia, quando há sol, use-o, por exemplo para o carro, o termoacumulador ou a bateria.";
  @override
  String get regelFeitExportHelftTitel =>
      "Painéis a partir de 2027: injetar até 50\u00A0%";
  @override
  String get regelFeitExportHelft =>
      "Os painéis que entrem em funcionamento em 2027 ou depois podem ficar limitados a injetar 50\u00A0% da sua potência até haver um contador inteligente com caixa de controlo. A partir de 20\u00A0kWp, o limite pode manter-se depois disso. Até 2\u00A0kWp, não se aplica. A meio do dia, quando há sol, use o resto em casa.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Tarifa de rede conforme a hora";
  @override
  String get regelFeitNettariefTijd =>
      "Com uma bomba de calor, um carregador ou uma bateria que o operador de rede pode controlar (§ 14a) e um contador inteligente, pode escolher uma tarifa de rede que muda com a hora. O seu operador de rede fixa as horas todos os anos.";
  @override
  String get regelFeitExportVastTitel =>
      "Um pouco mais pela energia injetada, durante nove anos";
  @override
  String get regelFeitExportVast =>
      "Os clientes da PG&E e da SCE que peçam a ligação de painéis novos antes do fim de 2027 recebem durante nove anos créditos um pouco mais altos pela energia que injetam na rede.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problemas com o seu comercializador?";
  @override
  String regelFeitHulp(String naam) =>
      "Reclame primeiro junto da empresa. Sem solução? $naam dá-lhe ajuda gratuita.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "O apoio à bateria doméstica está a diminuir";
  @override
  String get regelFeitAccusubsidie =>
      "O apoio do Estado para uma bateria doméstica desce por etapas. Conta o dia em que a bateria é instalada, não o dia da encomenda.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Sem imposto sobre a eletricidade injetada";
  @override
  String get regelFeitBelastingvrij =>
      "Não paga imposto sobre o rendimento pelo que recebe pela eletricidade que injeta a partir de casa, até um limite por ano.";
  @override
  String get regelFeitKortingWegTitel =>
      "Fim do benefício fiscal por injetar";
  @override
  String get regelFeitKortingWeg =>
      "Pela eletricidade injetada desde 2026 já não há benefício fiscal. Por isso, usar a sua própria energia solar vale mais do que antes.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "O preço fixo acaba ao fim de 10 anos";
  @override
  String get regelFeitTienJaarPrijs =>
      "Recebe um preço fixo pela sua energia solar durante 10 anos. Depois, escolha um novo comprador ou use mais em casa. Sem novo contrato, não recebe nada.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "O regime antigo dura 10 anos";
  @override
  String get regelFeitTienJaarOud =>
      "Ainda tem o regime antigo, em que a eletricidade injetada é descontada do seu consumo? Acaba 10 anos depois de os painéis começarem a funcionar. Veja essa data. Depois, compensa mais usar a energia solar em casa.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Apoio para painéis solares em casa";
  @override
  String get regelFeitSubsidiePanelen =>
      "Pode receber um apoio do Estado para painéis solares na sua casa. Peça-o no site oficial, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Agora sem IVA em painéis e baterias";
  @override
  String get regelFeitGeenBtw =>
      "Vai instalar painéis solares ou uma bateria doméstica? Agora não paga IVA. Depois será de 5\u00A0%. Se os comprar sem instalação, paga IVA.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Um extra por injetar nas horas de ponta";
  @override
  String get regelFeitPiekVergoeding =>
      "Os operadores de rede têm de pagar pela eletricidade que as casas injetam nas horas de ponta. Pergunte ao seu comercializador quais são as horas e quanto recebe.";
  @override
  String get regelFeitUurprijsTitel =>
      "Escolher preços por hora";
  @override
  String get regelFeitUurprijs =>
      "Ainda recebe um preço mensal pela eletricidade injetada? Pode pedir preços por hora ao seu comercializador. Assim, pode ser-lhe paga uma parte maior do saldo que sobrar. Não é possível voltar ao preço mensal.";
  @override
  String get regelFeitAftrekTitel =>
      "Dedução fiscal para painéis de 2026";
  @override
  String get regelFeitAftrek =>
      "Instalou e pagou painéis solares em casa em 2026? Pode deduzir uma parte no imposto sobre o rendimento. Indique-o na declaração de 2026 e guarde as faturas.";
  @override
  String get regelFeitDelenTitel =>
      "Partilhar energia solar";
  @override
  String get regelFeitDelen =>
      "Pode partilhar através da rede a energia solar que não usa com outras moradas, por exemplo de familiares ou vizinhos. Tem de o registar primeiro. As regras estão na fonte.";
  @override
  String get regelFeitVerlooptTitel =>
      "O seu crédito expira";
  @override
  String regelFeitVerloopt(int maanden) =>
      "O crédito pela eletricidade injetada é válido durante $maanden meses. Depois, já não é descontado na fatura. Use-o a tempo.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Usar o crédito noutra casa";
  @override
  String get regelFeitAnderHuis =>
      "Sobrou-lhe crédito da eletricidade injetada? Também o pode usar noutra casa em seu nome, com o mesmo operador de rede ou comercializador. Informe-se.";
  @override
  String get regelFeitPerMaandTitel =>
      "Acerto mês a mês";
  @override
  String get regelFeitPerMaand =>
      "A eletricidade injetada só é compensada com a que vai buscar à rede no mesmo mês. Por isso, nos meses de sol, use o máximo que puder em casa.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Registe os seus painéis solares";
  @override
  String get regelFeitAanmelden =>
      "Os painéis solares ligados à rede têm de ser registados na Eskom ou no seu município. Recebe a eletricidade diretamente da Eskom? Então, por agora, o registo é gratuito para sistemas até 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "Quer dinheiro pela sua eletricidade? Faça um contrato";
  @override
  String get regelFeitContract =>
      "Só recebe dinheiro pela eletricidade injetada se tiver um contrato com um comprador. Sem contrato, a sua eletricidade vai para a rede de graça.";
  @override
  String get regelFeitHelftTitel =>
      "Venda até metade";
  @override
  String get regelFeitHelft =>
      "Normalmente pode vender à rede até metade da eletricidade do seu telhado. Como família, não precisa de registar uma empresa para isso.";
  @override
  String get regelFeitKortingOverTitel =>
      "Sobrou crédito fiscal de anos anteriores?";
  @override
  String get regelFeitKortingOver =>
      "Já não há crédito fiscal federal para painéis solares instalados depois de 2025. Sobrou-lhe parte de um crédito anterior? Pode passá-la para a próxima declaração.";
  @override
  String get regelFeitOudeDatumTitel =>
      "O regime antigo acaba numa data fixa";
  @override
  String get regelFeitOudeDatum =>
      "Ainda tem o regime antigo, em que a eletricidade injetada é descontada do seu consumo? Acaba para todos na data indicada aqui. Depois, compensa mais usar a energia solar em casa.";
  @override
  String get regelFeitMeldNaTitel =>
      "Painéis solares novos? Registe-os";
  @override
  String regelFeitMeldNa(String naam) =>
      "Registe os painéis solares novos: $naam. Se o fizer nas quatro semanas após a entrada em funcionamento, está dentro do prazo.";
  @override
  String get regelNetbeheerderDno =>
      "junto do seu operador de rede regional (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Primeiro registar, depois ligar";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Registe os painéis solares antes de produzirem eletricidade: $naam. Muitas vezes é a empresa instaladora que o faz. Pergunte.";
  @override
  String get regelFeitNulBtwTitel =>
      "Sem IVA nos painéis solares em casa";
  @override
  String get regelFeitNulBtw =>
      "Vai instalar painéis solares na sua casa? Não paga IVA pelos painéis nem pela instalação.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Sistema pequeno? Sem imposto sobre o rendimento";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Vende eletricidade dos painéis solares da sua própria casa? Com um sistema pequeno, não paga imposto sobre o rendimento por isso. A fonte indica até que tamanho.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "O pagamento dura 20 anos";
  @override
  String get regelFeitTwintigJaar =>
      "O pagamento legal pela eletricidade injetada dura 20 anos. Veja quando acaba o seu. Assim, pode escolher outra opção a tempo.";
  @override
  String get regelFeitUurMarktTitel =>
      "O pagamento segue o preço do momento";
  @override
  String get regelFeitUurMarkt =>
      "Não tem outro acordo com o operador da rede? Então o pagamento pela eletricidade injetada segue o preço de mercado desse momento. Nas horas de sol pode ser baixo. Os sistemas pequenos mantêm um pagamento mínimo.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Painéis reduzidos à distância numa emergência";
  @override
  String get regelFeitOpAfstand =>
      "Tem de ser possível reduzir ou desligar à distância os painéis solares novos. Só acontece numa emergência na rede, como último recurso. Por vezes, só se aplica a partir de certo tamanho.";
  @override
  String get regelFeitStopcontactTitel =>
      "Energia solar quando falta a luz";
  @override
  String get regelFeitStopcontact =>
      "Faltou a luz? Muitos sistemas solares têm um modo de emergência com tomada própria. Veja já onde fica essa tomada e como se liga esse modo.";
  @override
  String get regelFeitSteunTitel =>
      "Apoio para painéis solares em casa";
  @override
  String regelFeitSteun(String naam) =>
      "Há um apoio para painéis solares na sua casa: $naam. Veja na fonte se o pode receber. Faça-o antes de encomendar.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Vista simples';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Mostra só o que tem de fazer a seguir, em letra grande.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Mais contraste';
  @override
  String get meerContrastUitleg =>
      'Texto mais escuro e contornos mais nítidos, mesmo que o telemóvel não o peça.';
  @override
  String get planAlleTijden =>
      'Todas as horas e marcar';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Hora de início, botão e porquê', other: '$n aparelhos · horas de início, botões e porquê');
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
      'A app ainda não sabe como paga a eletricidade. Por isso ainda não dá uma hora. Veja a sua fatura: se tiver dois preços diferentes por kWh, tem horas mais baratas.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Está certo? Numa bateria costuma estar escrito Ah. $ah\u00A0Ah a $volt\u00A0V são $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Os bombeiros da Cornualha desaconselham deixar a máquina de lavar roupa ou a de secar a funcionar de noite. Prefere que não seja à noite?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Carro: carregue ${_das(from)} ${_as(to)} a $amps\u00A0A por fase. Carregar devagar mantém baixo o seu pico mais alto do mês.';
  @override
  String get ampMinVraag =>
      "Qual é a corrente de carga mais baixa do seu carro?";
  @override
  String get autoTraagVerlies =>
      'Carregar devagar perde um pouco mais de energia no carregador do carro.';
  @override
  String get frTempoNoot =>
      'Tempo: a app ainda não conhece a cor do dia. Conta cada dia como um dia azul. Nos dias vermelhos, as horas caras custam muito mais.';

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
      '${clockChanged ? ' A hora mudou uma hora.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Localidades encontradas: $n';
  @override
  String plaatsGekozen(String naam) => 'Escolhida: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Mudou de casa na mesma localidade?';
  @override
  String get helpGetallenFout =>
      'A app não consegue ler os números agora. Tente novamente. Não resulta? Envie-nos simplesmente uma mensagem normal.';
  @override
  String get checkGetallenFout => 'A app não consegue ler os números agora. Tente novamente.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Horas indicadas na hora de $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Para os preços da eletricidade e as horas baratas da sua zona, e para o tempo. Sem morada, sem GPS: basta uma localidade próxima.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Dias de sol: todos os dias entre ${_a(van)} e ${_a(tot)}. Avisamos se isso mudar.';
  @override
  String get nieuweTelefoonBackup =>
      'A cópia de segurança automática está desligada neste telemóvel.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen dias com tudo aberto. Depois, a hora com mais sol de hoje continua grátis; pelo resto paga uma única vez, se quiser.";
  @override
  String get welkomAuto =>
      "Também funciona para o seu carro elétrico.";
  @override
  String get boilerKlokSeizoenDal =>
      "Termoacumulador: pouco sol nestas semanas. Deixe-o aquecer nas suas horas baratas.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Termoacumulador: pouco sol nestas semanas. A hora não muda a sua fatura.";
  @override
  String get boilerVoetDal =>
      "Pouca água quente no inverno? Acrescente um segundo bloco nas suas horas baratas. Não regule o termoacumulador abaixo de 60 °C.";
  @override
  String get boilerVoetEenPrijs =>
      "Pouca água quente no inverno? Acrescente um segundo bloco. Não regule o termoacumulador abaixo de 60 °C.";
  @override
  String get anderBalkonVraag =>
      "Também outra varanda?";
  @override
  String get anderBalkonJa =>
      "Sim, outro sítio";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "O seu novo local: $name. O seu kit solar de varanda está agora montado de outra forma? Então a app apaga a sombra, a potência do seu inversor e a produção do ano passado. O que a app aprendeu sobre o seu kit solar de varanda também desaparece. O seu registo e a sua poupança ficam."
      : "O seu novo local: $name. Outro telhado ou outros painéis? Então a app apaga a sombra, a potência do seu inversor e a produção do ano passado. O que a app aprendeu sobre os seus painéis também desaparece. O seu registo e a sua poupança ficam.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'menos de $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Tem uma cópia de segurança? Então reponha-a.';
  @override
  String get onleesbaarBackupKnop => 'Repor a cópia de segurança';
  @override
  String allesWissenBackupMap(String map) =>
      'As suas cópias de segurança na pasta «$map» ficam lá. Se quiser, pode apagá-las manualmente.';
  @override
  String get toegankelijkheid => 'Acessibilidade';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam criou um novo código. Peça o novo código a $naam e introduza-o abaixo.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Alguém da sua família criou um novo código. Peça o novo código e introduza-o.'
      : '$naam criou um novo código. Peça o novo código a $naam e introduza-o.';
  @override
  String get huisNieuweCodeTitel => 'Novo código de ligação';
  @override
  String get huisCodeInvullen => 'Introduzir código';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Não mostrar novamente';
  @override
  String get tegelLabel => 'Quando ligar?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Junto à máquina';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam: começa por volta ${_das(aan)} e termina cerca ${_das(klaar)}";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Para esta altura do ano, hoje é um bom dia.';
  @override
  String get maandZonMinder =>
      'Houve menos sol do que o normal para esta altura do ano. A culpa foi do tempo, não sua.';
  @override
  String get maandZonMeer =>
      'Houve mais sol do que o normal para esta altura do ano.';
  @override
  String get maandZonGewoon =>
      'Houve mais ou menos o sol normal para esta altura do ano.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "A hora pouco importa: ligar entre ${_a(van)} e ${_a(tot)}";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: a hora pouco importa, ligar entre ${_a(van)} e ${_a(tot)}";
  @override
  String get heelGoedMoment => "Muito bom momento";
  @override
  String get goedMoment => "Bom momento";
  @override
  String get prijsVastZonSchatting =>
      "Os preços de amanhã já estão fixados. O sol ainda é uma estimativa.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Última cópia: ${datumEind(datum)} Verificada: o ficheiro pode ser lido.';
  @override
  String get backupNietLeesbaar =>
      'Não foi possível voltar a ler bem a nova cópia. As cópias anteriores ficam guardadas. A app volta a tentar mais tarde.';
  @override
  String verhuisInhoud(int beurten) =>
      'Entradas no registo deste ficheiro: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Tudo o que a app verificou';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Ainda não foi obtida nenhuma previsão.'
      : 'Previsão obtida pela última vez: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'A app assume:';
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
      'Toque para alterar nas Definições.';
  @override
  String get snelVragen =>
      'Agora ou mais tarde?';
  @override
  String get snelVragenUitleg =>
      'Quanto sol tem se começar noutra altura.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Começa ${_as(tijd)}, como previsto? Então ${approxPercent(pct)} da eletricidade vem do seu próprio sol.';
  @override
  String snelNu(int pct) =>
      'Começa agora? Então são ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Prefere mais tarde? Então comece o mais tardar ${_as(tijd)}. É quase tão bom.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Tem de ser dentro de $duur? Então comece ${_as(tijd)}. Assim ${approxPercent(pct)} vem do seu próprio sol.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Nova previsão: agora começa ${_as(nu)} (antes $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Eclipse solar $venster: aqui a lua tapa até cerca de ${percent(procent)} do sol. Os seus painéis produzem então menos energia.";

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
      'O seu comercializador ou operador de rede enviou uma mensagem sobre hoje? Indique aqui as horas. A app planeia hoje à volta delas. Amanhã desaparecem.';
  @override
  String get specialLieverNiet =>
      'De preferência não usar eletricidade';
  @override
  String get specialJuist =>
      'Usar eletricidade precisamente nessa altura (grátis ou muito barata)';
  @override
  String get specialVan =>
      'A partir de que horas?';
  @override
  String get specialTot =>
      'Até que horas?';
  @override
  String get specialFout =>
      'A hora de fim tem de ser depois da hora de início.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Pediu para não usar eletricidade hoje ${_das(from)} ${_as(to)}. A app não planeia nada nessa altura.'
      : 'Indicou que hoje a eletricidade é grátis ou muito barata ${_das(from)} ${_as(to)}. A app escolhe essas horas quando pode.';
  @override
  String get prijsVanafKnop =>
      'Novo preço a partir de uma data';
  @override
  String get prijsVanafUitleg =>
      'Por exemplo, um novo contrato a partir de 1 de janeiro. O dia também pode já ter passado. Até esse dia a app conta com o seu preço atual, depois com o novo. O que poupou em anos anteriores mantém o preço antigo. Mas o que poupou nesse ano antes desse dia passa a contar com o preço novo.';
  @override
  String get prijsVanafDag =>
      'A partir de';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'A partir de $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'A app fica a $min minutos do início e do fim das horas baratas, se o programa ainda couber. O relógio do seu contador pode estar um pouco desacertado. Estes $min minutos são uma escolha da própria app.';
  @override
  String margeRandPastNiet(int min) =>
      'Com $min minutos de distância do início ou do fim das horas baratas, este programa não cabe. Por isso fica perto do limite. Procure respeitar esta hora à risca.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Há uma árvore ou uma casa à frente do sol? Escolha até que horas ou a partir de que horas os painéis ficam à sombra. Nessas horas a app só conta a luz do céu, não o sol direto. A app lembra-se do dia em que faz esta escolha. Noutros meses o sol está noutro sítio; então a app calcula a hora sozinha. Uma árvore que perde as folhas não segue esta regra.";
  @override
  String get terugleverGrens =>
      "O seu inversor pode injetar no máximo";
  @override
  String get terugleverGrensUitleg =>
      "Vazio = sem limite. O seu operador de rede ou instalador sabe. A app só o usa para a hora de carga da sua bateria.";
  @override
  String accuLaadPas(String tijd) =>
      "Deixe a sua bateria carregar hoje só a partir ${_das(tijd)}. Assim ainda tem espaço quando o seu sol passar do seu limite. Nem todas as apps de bateria deixam definir uma hora de início.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Deixe a sua bateria carregar amanhã só a partir ${_das(tijd)}. Assim ainda tem espaço quando o seu sol passar do seu limite. Nem todas as apps de bateria deixam definir uma hora de início.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Se o sol vier como previsto, assim guarda cerca de $kwh\u00A0kWh de sol que, de outro modo, se perderiam acima do seu limite de injeção de $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "O SunMoment ainda não pode usar a câmara. Ative a câmara nas definições do telemóvel. Ou cole ou escreva o código.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "Na Alemanha e no Luxemburgo também paga uma tarifa de rede por kWh (Netzentgelt). Está na sua fatura. Some-a a «$allInBelasting».";
  @override
  String get allInEnerginet =>
      "A app não soma a tarifa de rede nem a tarifa de sistema da Energinet. Aparecem à parte na sua fatura. Some-as a «$allInBelasting».";
  @override
  String get contractNorgespris =>
      "Tem Norgespris? Escolha então «$contractEen». Com Norgespris o preço da eletricidade é igual em todas as horas.";
  @override
  String get tariefPrijzenGelijk =>
      "Os seus preços são iguais. Então a hora não muda nada na sua fatura. Escolha antes «$contractEen».";
  @override
  String get blokGelijk =>
      'O início e o fim são iguais. Escolha outra hora de fim.';
  @override
  String get alNetUrenAlEr =>
      "Estas horas já estão na lista.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Arredondado aos quartos de hora: $uren.";
  @override
  String get blokHalf =>
      'Escolha uma hora de início e uma de fim. Caso contrário, este bloco não conta.';
  @override
  String get prijsAndereOok =>
      'Indique também o outro preço.';
  @override
  String contractLiepKop(String datum) =>
      "O seu contrato terminava a $datum. As suas horas baratas e o preço ainda estão certos?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Com os preços por hora que a app conhece agora, pagaria cerca de $verschil a menos por kWh do que com este preço fixo. Um ou dois dias dizem pouco sobre um ano inteiro.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Com os preços por hora que a app conhece agora, este preço fixo seria cerca de $verschil por kWh mais baixo. Um ou dois dias dizem pouco sobre um ano inteiro.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Vai programar mais tarde? A app mostra então a definição certa.';
  @override
  String get gisterenAlGezet => 'Já programou o temporizador ontem à noite? Deixe-o como está.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Vai programar mais tarde? Escolha a definição com fim por volta ${_das(tijd)}.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: programe para arrancar amanhã por volta ${_das(tijd)}.';
  @override
  String get prijsVanafKosten =>
      'Os custos de injeção também mudam? Altere-os nesse dia.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'A hora muda pouco na sua fatura';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'A sua bomba de calor usa sozinha a energia do sol. Sobra muito pouco para os seus aparelhos.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "nenhuma";
  @override
  String stroomkaartGoedkoop(String tijden) => "Barato: $tijden";
  @override
  String get stroomkaartTikHint => "Toque numa hora para ver mais.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Continua grátis: as horas baratas de hoje e, assim que os preços forem conhecidos, as de amanhã.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag um ciclo de um aparelho pode ter ${approxKwh(kwhDag)} de sol próprio, ${isToday ? 'hoje' : 'amanhã'} ${approxKwh(kwhNu)}. A app só diz «deixe» quando um dia seguinte dá pelo menos $grens\u00A0kWh a mais.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag um ciclo de um aparelho pode ter ${approxKwh(kwhDag)} de sol próprio, ${isToday ? 'hoje' : 'amanhã'} ${approxKwh(kwhNu)}. ${isToday ? 'Hoje' : 'Amanhã'} não há um bom momento de sol para os seus aparelhos; nesse dia, provavelmente sim.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Os mesmos painéis? Então a app apaga a sombra e o que aprendeu sobre os seus painéis. Os seus painéis${batterij ? ' e a sua bateria' : ''} ficam.";
  @override
  String get verhuisKoppelVraag =>
      "Os aparelhos ligados vão consigo?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Ligados: $namen.\n\nSe os levar, mantenha as ligações. Ficam para trás? Então a app deixa de os ler e apaga as chaves e palavras-passe deles deste telemóvel. Só leva alguns? Mantenha-os por agora e desligue os outros em «$plek».";
  @override
  String get verhuisKoppelHoud => "Manter as ligações";
  @override
  String get verhuisKoppelWeg => "Apagar as ligações";
  @override
  String verhuisOokGewist(String namen) => 'Também se apaga: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Com «$ja» também se apaga: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Escolha um número entre $van e $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Os seus preços de eletricidade e as suas respostas sobre o contrato também são apagados.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Este temporizador não vai além da duração do programa. A app indica então uma hora para ligar o aparelho à mão.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Configurou a app de novo? Então escolha «$bestand». Aí estão os seus dados de antes.";
  @override
  String get backupTelefoonKwijt =>
      "A pasta está neste telemóvel? Então a cópia perde-se se o telemóvel se perder ou avariar. De vez em quando, guarde o ficheiro também noutro sítio.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Primeiro, a app guarda uma cópia dos seus dados atuais na sua pasta de cópias. Essa cópia tem «voor-overzetten» no nome.";
  @override
  String get verhuisKopieMislukt =>
      "Não foi possível fazer a cópia. Nada mudou. Quer transferir os dados mesmo assim? Desligue primeiro a cópia de segurança automática.";
  @override
  String get backupVoorOverzetten =>
      "Quer voltar ao que tinha antes de transferir um ficheiro? Escolha o ficheiro com «voor-overzetten» no nome.";
  @override
  String get backupGemaakt => "Cópia de segurança feita.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Tem um contador digital e o seu kit fornece menos de $watts watts? Então não precisa de o registar. Em todos os outros casos, registe-o junto do operador de rede.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Não encontrámos aqui um limite oficial. A app conta com kits até $watts watts.";
  @override
  String get regelStekkerMelden =>
      "Comunique o seu kit ao seu operador de rede.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Abaixo de $watts watts e com um contador digital, não tem de comunicar o seu kit. A partir de $watts watts, ou com um contador antigo, comunique-o ao seu operador de rede.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Veja também se as horas baratas custam mesmo menos. Muitos comercializadores cobram o mesmo.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Tarifa de rede acima da sua potência de referência";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Mudou de casa. O seu operador de rede pode agora ser outro.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Conta a forma como o seu carro carrega, não a ligação da sua casa. Não sabe? Escolha 1 fase.";
  @override
  String get ampUitleg =>
      "Encontra isto na app ou na placa de características do seu carregador. Se o carro carregar com menos corrente, escolha o que o carro aceita.";
  @override
  String autoGemeten(String kw) =>
      "Medido pelo seu carregador: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Usar";
  @override
  String get autoZelfUitleg =>
      "A app deixa então de dar horas de carga para o seu carro.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Defina então a corrente de carga para $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "A app calcula para já com 1 fase e $amps\u00A0A de corrente de carga. Tem 3 fases ou outra corrente? Então altere isso em $where."
      : "A app calcula para já com 1 fase e $amps\u00A0A de corrente de carga. Carrega com outra corrente? Altere isso em $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Frigorífico: kWh por ano (na etiqueta energética)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Está certo? Numa bateria costuma estar escrito Ah. $ah\u00A0Ah são ${withKwh(kwh12)} a 12\u00A0V, ${withKwh(kwh24)} a 24\u00A0V ou ${withKwh(kwh48)} a 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Está em viagem? Então escolha em $instellingen → $grpPlaatsPanelen → $grpPlaats onde está agora. Veja também se a orientação dos seus painéis ainda está certa.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} por dia";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Consumo fixo por dia, sem os aparelhos grandes: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "A sua bateria desce abaixo de ${percent(pct)} da parte utilizável? Então a app diz que o dia está apertado. É a sua reserva, caso a previsão do tempo falhe.";
  @override
  String get aannameOgStart =>
      "A app não sabe quão cheia está a sua bateria? Então conta como se a parte utilizável estivesse a meio.";
  @override
  String aannameOgWeg(String kwh) =>
      "Está fora? Então a app conta ${withKwh(kwh)} por dia. Se não preencher nada, é um quarto do seu consumo fixo.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "O preço nas horas baratas é mais alto do que nas horas caras. Está correto?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Uma dica conta assim que toca em «$doeIk».';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Não tem painéis solares e a app não consegue mostrar os seus preços por hora. Enquanto for assim, tudo na app continua gratuito.";
  @override
  String get gratisVoorJouProefAl =>
      "Não tem painéis solares e paga o mesmo preço todo o dia. Então não há nada a desbloquear: tudo na app continua gratuito. Se juntar painéis, horas baratas ou preços por hora, não começa um novo período de teste gratuito. O seu período de teste anterior continua a valer.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Este ficheiro é demasiado grande. Um ficheiro do SunMoment é muito mais pequeno. Escolha o ficheiro criado no telemóvel antigo.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Localidades: GeoNames (CC BY 4.0). Curvas de consumo dos aparelhos: REFIT, University of Strathclyde (CC BY 4.0). Ano solar por localidade: PVGIS, © União Europeia. A app alterou estes dados.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Vazio = sem limite. O seu operador de rede ou instalador sabe. A app põe então os aparelhos pesados de preferência nas horas em que o seu sol passa desse limite.";
  @override
  String get eigenGrens =>
      "Potência máxima da sua ligação";
  @override
  String get eigenGrensUitleg =>
      "Vazio = sem limite. Por exemplo o seu disjuntor geral ou a potência contratada. A app avisa quando o seu plano ao todo passa do limite. Só o carro recebe então outra hora ou uma corrente de carga mais baixa; o resto fica igual. Em kW: 3 × 25\u00A0A são cerca de 17 kW, 1 × 40\u00A0A cerca de 9 kW, 6,9\u00A0kVA cerca de 6,9 kW.";
  @override
  String get eigenGrensIt =>
      "Em Itália, a maioria das casas tem 3\u00A0kW; o contador permite pelo menos mais 10\u00A0%, cerca de 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Um depois do outro, não ao mesmo tempo: isso ajuda a ficar abaixo do seu limite de $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Por volta ${_das(tijd)} o seu plano consome ao todo cerca de $kw. É mais do que o seu limite de $grens. Ponha um aparelho mais tarde.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Ao mesmo tempo: $lijst. A app soma uma estimativa do que o resto da casa gasta.";
  @override
  String get eigenGrensDeAuto => "o carro";
  @override
  String get eigenGrensDeBoiler => "o termoacumulador";
  @override
  String eigenGrensAuto(String pad) =>
      "O carro está a carregar nessa altura? Escolha uma corrente de carga mais baixa ($pad) ou carregue mais tarde.";
  @override
  String get klaarVoor =>
      "Pronto antes de";
  @override
  String get klaarVoorUitleg =>
      "Tem de acabar a tempo? Então a app escolhe o melhor momento que termina antes.";
  @override
  String get klaarVoorGeen =>
      "Sem hora fixa";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam, para terminar antes ${_das(tijd)}: cerca de $kwh menos de sol próprio do que no melhor momento.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam, para terminar antes ${_das(tijd)}: hoje não cabe no seu sol.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Amanhã o sol não vai encher a sua bateria. Quer carregá-la esta noite nas horas baratas ($van–$tot)? Então bastam cerca de $lo a $hi\u00A0kWh. Apenas uma estimativa: a app não está ligada à sua bateria, não conhece o nível real e não controla nada.";
  @override
  String get accuNetDynamisch =>
      "Com preços que mudam a cada hora, a app não aconselha sobre carregar a bateria da rede esta noite: precisa de horas baratas fixas.";
  @override
  String get accuNetNiet =>
      "Amanhã o sol enche a sua bateria. Então não é preciso carregá-la da rede esta noite. Apenas uma estimativa: a app não está ligada à sua bateria, não conhece o nível real e não controla nada.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Amanhã o sol não vai encher a sua bateria. Quer carregá-la esta noite nas horas baratas ($van–$tot)? Então bastam cerca de $lo a $hi\u00A0kWh. Uma estimativa a partir do nível atual da sua bateria ligada. A app não controla nada.";
  @override
  String get accuNetNietGemeten =>
      "Amanhã o sol enche a sua bateria. Então não é preciso carregá-la da rede esta noite. Uma estimativa a partir do nível atual da sua bateria ligada. A app não controla nada.";
  @override
  String get accuZonderPanelen =>
      "Sem painéis, a sua bateria só carrega a partir da rede.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Isso é cerca de $lo a $hi\u00A0% da sua bateria.";
  @override
  String get accuNetPiek =>
      "Carregue devagar, distribuído por essas horas, não à potência máxima: assim o carregamento não cria um novo pico mensal.";
  @override
  String get accuNetGrens =>
      "Carregue devagar, distribuído por essas horas, não à potência máxima: assim a sua casa, com o carro e outros aparelhos, fica mais facilmente abaixo do seu próprio limite.";
  @override
  String get vergelijkMetPanelen =>
      "Com painéis, esta conta só diz respeito à eletricidade que tira da rede.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Aqui a compensação é feita por período horário: a eletricidade solar que injeta de dia costuma valer menos se consumir à noite. Por isso, usá-la em casa durante o dia compensa.";
  @override
  String get regelPiekPerDag =>
      "Uma parte dos custos de rede depende do quarto de hora com o seu consumo mais alto de cada dia. Esses picos diários somam-se em toda a fatura. Muitos aparelhos grandes ao mesmo tempo encarecem-na.";
  @override
  String get regelPiekAfschakelen =>
      "Tem uma potência contratada. Se usar mais ao mesmo tempo, o contador corta a luz e tem de a religar. Muitos aparelhos grandes ao mesmo tempo podem fazê-lo disparar.";
  @override
  String get piekNotitieAfschakelen =>
      "Um depois do outro, não ao mesmo tempo: assim fica abaixo da sua potência contratada e o contador não corta a luz.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Contrato até";
  @override
  String get contractTotUitleg =>
      "Indica a data de fim? Cerca de seis semanas antes recebe um único cartão, calmo, para rever o contrato.";
  @override
  String get nietIngevuld =>
      "Por preencher";
  @override
  String contractEindeKop(String datum) =>
      "O seu contrato termina a $datum. Um bom momento para rever com calma:";
  @override
  String get contractKijkUren =>
      "se tem horas baratas, e quais";
  @override
  String get contractKijkTerug =>
      "quanto lhe custa ou rende a eletricidade que injeta";
  @override
  String get contractKijkSoort =>
      "um preço fixo ou um preço por hora";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Comparar a injeção";
  @override
  String get terugVergelijkUitleg =>
      "Quanto lhe renderia injetar na rede com outra oferta? Introduza os valores de uma oferta que encontrou.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "O seu valor atual: $vergoeding por kWh injetado.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Os seus custos de injeção atuais: $kosten por kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Os seus custos de injeção por ano (valor fixo ou por escalão)";
  @override
  String get terugVergelijkVergoeding =>
      "Valor da oferta por kWh injetado";
  @override
  String get terugVergelijkKosten =>
      "Custos de injeção da oferta por kWh (nenhum: deixe vazio)";
  @override
  String get terugVergelijkVast =>
      "Custos de injeção da oferta por ano, valor fixo ou por escalão (nenhum: deixe vazio)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Se injetar tanto como no ano passado (${withKwh(kwh)}), esta oferta rende-lhe mais ${approx(bedrag)} por ano. É uma estimativa.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Se injetar tanto como no ano passado (${withKwh(kwh)}), o seu contrato atual rende-lhe mais ${approx(bedrag)} por ano. É uma estimativa.";
  @override
  String get terugVergelijkNodig =>
      "Introduza o valor da oferta e os kWh injetados no ano passado. Depois a app compara.";
  @override
  String get terugVergelijkEigenNodig =>
      "Introduza primeiro o seu valor por kWh injetado. Depois a app pode comparar.";
  @override
  String get terugVergelijkGrens =>
      "Como calculamos: os seus kWh do ano passado vezes o valor menos os custos por kWh, menos os custos por ano. Outros custos e descontos não estão incluídos.";
  @override
  String get terugVergelijkUurprijs =>
      "Recebe o preço de cada hora pelo que injeta. Por isso, a app não pode comparar a injeção com um valor fixo.";
  @override
  String get slimStekkerKopieer =>
      "Copiar horas para uma tomada inteligente";
  @override
  String get slimStekkerUitleg =>
      "Texto simples para a app da tomada ou do carro. Nada é ligado nem enviado.";
  @override
  String slimStekkerAuto(String venster) =>
      "Carregar o carro: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Copiado. Cole-o na app da tomada ou do carro.";
  @override
  String get machineNotitie =>
      "Nota junto à máquina";
  @override
  String get machineNotitieUitleg =>
      "Uma linha que vê quando está junto à máquina, por exemplo: escolher o programa Eco 40.";
  @override
  String get systeemTitel =>
      "O seu sistema";
  @override
  String get systeemUitleg =>
      "Para mais tarde: quem o instalou e até quando vale a garantia. Tudo pode ficar vazio. Vai na sua cópia de segurança.";
  @override
  String get systeemInstallateur =>
      "Instalador";
  @override
  String get systeemGeplaatst =>
      "Instalado a";
  @override
  String get systeemGarantie =>
      "Garantia até";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Nível: ${percent(pct)} ($moment). A app conta a partir daí.";
  @override
  String get boilerOpwarmUren =>
      'Tempo de aquecimento (a partir de frio)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Fonte: MeteoSwiss (ICON-CH), CC BY 4.0, modificado";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Gerador: ${isToday ? 'hoje' : 'amanhã'} não é preciso. O sol enche a bateria na mesma.";
  @override
  String ogWeerVoor(String plaats) =>
      "A meteorologia é para $plaats. Está noutro sítio? Escolha o local ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Mais de $max? Escolha $max. Em $pad junta o resto como um segundo lado do telhado.";
  @override
  String get aannamePanelenGeschat =>
      "O número de painéis é uma estimativa: na configuração ainda não o sabia.";
  @override
  String get accuStandHuisUitleg =>
      "Veja na app da bateria ou do inversor. Introduza a percentagem que lá aparece.";
  @override
  String get allInZonderNettarief =>
      "A isto junta-se a tarifa de rede do seu operador. A app conta com ela.";
  @override
  String frAchtUren(String duur) =>
      "Em França, um contador com horas de vazio tem 8 horas de vazio por dia. Introduziu $duur. Falta algum bloco, por exemplo à tarde?";
  @override
  String totaalBeurten(int runs) =>
      '${_n(runs, 'ciclo', 'ciclos')} com energia solar';
  @override
  String get hetHelePlan =>
      "O plano completo";
  @override
  String get gebruiktAanname =>
      "É um ciclo habitual: a app assume este consumo.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: para a app, um programa dura $duur.";
  @override
  String get timerAndersKop =>
      "Não corresponde bem?";
  @override
  String timerAndersUitleg(String geen) =>
      "A sua máquina só deixa escolher uma hora de início, como início às 10:00? Escolha então «$geen» e defina essa hora na máquina. A app só planeia então nos dias em que há alguém em casa. O temporizador não desce tanto como a app diz? Ligue então a máquina nesse momento.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "A sua bateria plug-in não chega a encher: o sol só a carrega com ${approxKwh(kwh)}. O que liga de dia vem diretamente dos seus painéis.";
  @override
  String kaartSluitenVan(String titel) =>
      "Fechar: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Contado como $bedrag por kWh.";
  @override
  String get ogGeneratorOok =>
      "Carrega com eletricidade do cais ou em andamento? Introduza aqui essas horas e kW.";
  @override
  String get ecoDuurtLanger =>
      "Mas demora mais tempo.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam, para terminar antes ${_das(tijd)}: custa mais do que no momento mais barato.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam, para terminar antes ${_das(tijd)}: não cabe. Sem essa hora de fim haveria um momento.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Não atualizado: a casa desta ligação foi apagada, por isso a app já não partilha nada. Para voltar a partilhar, toque em «$huisOntkoppelen». Depois peça o código à outra pessoa da casa e toque em «$huisHebCode».';
  @override
  String get uitnodigingUitleg =>
      'Envie este código para o telemóvel novo ou deixe-o ler o código QR. Esse telemóvel mostra então um número; toque aqui no mesmo número. Só então fica ligado.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Válido até ${_as(tijd)}, para um telemóvel.';
  @override
  String get uitnodigingGeldig =>
      'O código funciona uma vez, durante 10 minutos.';
  @override
  String get uitnodigingMaken =>
      'A criar o convite…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Sem ligação ao servidor de ligação. Tente novamente.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam quer ligar-se. Que número aparece nesse telemóvel?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Um telemóvel quer ligar-se. Que número aparece nesse telemóvel?';
  @override
  String get uitnodigingWeigerKnop =>
      'Não conheço, recusar';
  @override
  String get uitnodigingGeweigerd =>
      'Recusado. Nada foi partilhado.';
  @override
  String get uitnodigingKlaar =>
      'Ligado. Agora partilham os dados da casa.';
  @override
  String get uitnodigingMislukt =>
      'Não foi possível ligar. Nada foi partilhado; crie um código novo.';
  @override
  String get uitnodigingFoutGetal =>
      'Esse número estava errado. Nada foi partilhado; crie um código novo.';
  @override
  String get uitnodigingTeVeel =>
      'Dois telemóveis usaram este código. Por segurança foi parado; nada foi partilhado.';
  @override
  String get uitnodigingVerlopen =>
      'Este código expirou. Nada foi partilhado.';
  @override
  String get uitnodigingNieuw =>
      'Criar um código novo';
  @override
  String get uitnodigingGetalTitel =>
      'Toque neste número no telemóvel que já está ligado';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Toque no número $getal no telemóvel que já está ligado.';
  @override
  String get uitnodigingWachten =>
      'À espera do outro telemóvel…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'À espera de $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Este código já não funciona. Peça um novo.';
  @override
  String get hOntkoppeld =>
      'Desligado. Este telemóvel já não partilha nada.';
  @override
  String get hOntkoppeldLater =>
      'Desligado. O servidor será atualizado assim que houver ligação de novo.';
  @override
  String get hTeVaakGeprobeerd =>
      'Demasiadas tentativas de ligação a partir desta rede na última hora. Tente novamente daqui a uma hora.';
  @override
  String hTeVaakOver(int m) =>
      'Demasiadas tentativas de ligação a partir desta rede na última hora. Tente novamente daqui a ${_plural(m, one: '1 minuto', other: '$m minutos')}.';
  @override
  String get hScanGeenCode =>
      'Este código QR não é um código de ligação. Aponte a câmara para o código QR do outro telemóvel.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Continua ilegível. Reponha a cópia de segurança ou configure a app de novo.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Levar também as chaves dos aparelhos (encriptadas)";
  @override
  String get backupSleutelsUitleg =>
      "Assim não tem de ligar de novo os seus aparelhos num telemóvel novo. As chaves vão encriptadas no seu ficheiro, com uma frase-passe só sua.";
  @override
  String get backupSleutelsKies =>
      "Escolha uma frase-passe";
  @override
  String get backupSleutelsWaarschuwing =>
      "Use pelo menos 10 carateres. Sem esta frase-passe não pode repor as chaves. Não podemos ajudar com isso. Anote-a num lugar seguro.";
  @override
  String get backupSleutelsVeld =>
      "Frase-passe";
  @override
  String get backupSleutelsNogEens =>
      "Frase-passe outra vez";
  @override
  String get backupSleutelsTeKort =>
      "Use pelo menos 10 carateres.";
  @override
  String get backupSleutelsNietGelijk =>
      "As duas frases-passe não são iguais.";
  @override
  String get backupSleutelsAan =>
      "Ativar";
  @override
  String get backupSleutelsTerugVraag =>
      "Repor as chaves dos aparelhos?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Este ficheiro tem as chaves dos seus aparelhos, encriptadas. Escreva a sua frase-passe para as repor. Salta este passo? Então liga de novo os seus aparelhos.";
  @override
  String get backupSleutelsFout =>
      "Esta frase-passe não está certa. Tente de novo.";
  @override
  String get backupSleutelsOverslaan =>
      "Saltar";
  @override
  String get backupSleutelsKlaar =>
      "As chaves dos seus aparelhos foram repostas.";
  @override
  String get backupSleutelsMislukt =>
      "Não foi possível repor. Ligue de novo os seus aparelhos.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Inicie sessão de novo nestas ligações: $namen.";
  @override
  String get huisCodeLabel =>
      'Código de ligação. Use Copiar ou Partilhar.';
  @override
  String get backupSleutelsNietMee =>
      "As chaves dos seus aparelhos não puderam ir no ficheiro desta vez. Tente mais tarde.";
  @override
  String get backupMetSleutels =>
      "Com as chaves dos seus aparelhos, encriptadas.";
  @override
  String get backupZonderSleutels =>
      "Sem chaves dos aparelhos. Faça uma cópia nova.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Use mais carateres diferentes.";
  @override
  String get backupSleutelsToon =>
      "Mostrar a frase-passe";
  @override
  String get backupSleutelsVerberg =>
      "Ocultar a frase-passe";
  @override
  String get backupSleutelsOokHier =>
      "Levá-las também neste telemóvel";
  @override
  String backupSleutelsDatum(String datum) =>
      "Este ficheiro é de ${datumEind(datum)} Use a frase-passe que tinha nessa altura.";
  @override
  String get backupSleutelsInloggen =>
      "Algumas ligações podem ainda pedir que inicie sessão de novo.";
  @override
  String get backupSleutelsUitMelding =>
      "As cópias novas já não têm chaves dos aparelhos. Os ficheiros mais antigos ainda têm, encriptadas.";
  @override
  String get backupSleutelsVoorstel =>
      "Os campos abaixo já têm uma frase-passe forte para si: cinco palavras inglesas escolhidas ao acaso. Anote-a ou guarde-a no seu gestor de palavras-passe. Também pode escrever a sua.";
  @override
  String get backupSleutelsAndere =>
      "Outra frase-passe";
  @override
  String get backupSleutelsGekopieerd =>
      "Frase-passe copiada. Guarde-a num local seguro.";
  @override
  String get backupSleutelsTeZwak =>
      "Esta frase-passe é demasiado fácil de adivinhar. Torne-a mais longa com palavras que não tenham relação entre si, ou use a sugerida.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "A lista de regras retiradas expirou a $datum. A app continua a usá-la, mas não conseguiu obter uma mais recente.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Iniciar sessão de novo";
  @override
  String get verhuisSleutelsInBestand =>
      "Este ficheiro tem as chaves dos seus aparelhos, encriptadas. Tenha a sua frase-passe à mão.";
  @override
  String get nieuweTelefoonSleutels =>
      "Repor as chaves dos aparelhos";
  @override
  String get huisMetingenDelenAan =>
      "Partilhar as minhas medições com quem vive comigo";
  @override
  String get uitnodigingGastMislukt =>
      "Este telemóvel não conseguiu guardar a ligação. Peça um código novo.";
  @override
  String get uitnodigingWachtOvername =>
      "À espera de que o outro telemóvel o receba…";
  @override
  String get uitnodigingNietOvergenomen =>
      "O outro telemóvel não o recebeu. Crie um código novo.";
  @override
  String get uitnodigingGeenGetal =>
      "Não vê nenhum número no telemóvel novo? Toque então em «$uitnodigingWeigerKnop».";
  @override
  String get uitnodigingBlijvenProberen =>
      "Sem ligação. Continuamos a tentar.";
  @override
  String get huisUitlegPrijs =>
      "Ligue os telemóveis da sua casa. Assim, vê o que outra pessoa já ligou. Tudo é encriptado; nós não o conseguimos ler.";
  @override
  String get huisAlleenZonPrijs =>
      "A sua família vê o que ligou hoje ou ontem e a que horas, e também «$alGedaan». O que poupa conta só no seu próprio telemóvel. «$vandaagNiet» fica só para si.";
  @override
  String get uitnodigingNieuweApp =>
      "Ainda não tem o SunMoment no telemóvel? Instale a app, toque em «$alElders» no primeiro ecrã e cole o código.";
  @override
  String get uitnodigingEerstApp =>
      "O outro telemóvel ainda não tem o SunMoment? Instale lá primeiro a app. O código só funciona durante 10 minutos.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "No total cerca de $totaal\u00A0kWp ($wp por painel)";
  @override
  String get iOntkoppelenMislukt =>
      "Não foi possível desligar. Tente outra vez.";
  @override
  String get iOostEnWest =>
      "Este e oeste";
  @override
  String iRichtingGeschat(String richting) =>
      "Até saber, a app conta com o lado mais soalheiro: $richting.";
  @override
  String get iKwpWeetIk =>
      "Sei a potência total (kWp)";
  @override
  String get iKwpVeld =>
      "Potência total";
  @override
  String get iKwpUitleg =>
      "Está no orçamento ou na app do inversor. A app calcula o número de painéis.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: se tiver de ser, de preferência ${_as(tijd)}";
  @override
  String get lVoorDeZon =>
      "Antes do sol, para a máquina de secar aproveitar o sol.";
  @override
  String get bwZonEnPrijs =>
      "Escolhido pelo sol e pelo preço da eletricidade.";
  @override
  String get sJaarBedragFout =>
      "Escreva um valor por ano, com vírgula ou ponto.";
  @override
  String get sGetalGroterDanNul =>
      "Escreva um número maior que 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Sem sol, a sua casa usa $avondKw\u00A0kW à noite (o seu próprio valor) e $nachtKw\u00A0kW de madrugada (escolhido pela app).${warmtepompKw == null ? '' : " A sua bomba de calor também conta depois do sol: cerca de $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Indicou que do que entra volta a sair ${percent(pct)}. A app calcula com esse valor.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Bateria $nu na última medição ($tijd), mínimo $laag, máximo $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Medido enquanto a app estava aberta, aqui ou no telemóvel de alguém da família.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Ligado ${_as(aan)} · termina por volta ${_das(klaar)}';
  @override
  String akAanKlaar(String aan) =>
      'Ligado ${_as(aan)} · terminado';
  @override
  String get akAllesKlaar =>
      'Tudo terminado.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "O SunMoment é uma app independente da Gala Apps. Os fabricantes referidos não fizeram, testaram nem aprovaram a app e não dão ajuda com ela. As marcas pertencem aos seus donos e só aparecem aqui para dizer que aparelho pode ler.";
  @override
  String get koppelAlleenEigen =>
      "Ligue apenas um aparelho que seja seu ou que possa gerir. Se for do senhorio ou de outra pessoa, pergunte primeiro. Nunca contorne uma palavra-passe ou outra proteção.";
  @override
  String get koppelGevorderden =>
      "Para utilizadores avançados";
  @override
  String get koppelGevorderdenUitleg =>
      "Estes aparelhos leem-se por Modbus ou outra interface sem palavra-passe. É ligada por si ou pelo seu instalador. Leia primeiro o aviso.";
  @override
  String get koppelOpenWaarschuwing =>
      "Leia isto antes de ligar esta interface. Não tem palavra-passe. Enquanto estiver ligada, qualquer aparelho da sua rede doméstica, também o de um convidado ou um aparelho infetado, pode ler o seu aparelho e às vezes também comandá-lo. Não abra no router nenhuma porta para este aparelho. Volte a desligar a interface quando já não usar a ligação: desligar no SunMoment não o faz. Tem dúvidas? Deixe-a desligada; a app também funciona sem ligação.";
  @override
  String get koppelOpenUit =>
      "Volte a desligar a interface no seu aparelho quando já não a usar.";
  @override
  String get koppelNieuwLabel =>
      "Ligar aparelhos é novo e ainda foi pouco testado. O teste mostra logo se funciona consigo.";
  @override
  String get koppelNieuwUitleg =>
      "Esta ligação foi feita segundo a documentação do fabricante, mas ainda não foi confirmada por um relatório de teste de um aparelho real; o teste abaixo mostra logo se funciona consigo.";
  @override
  String get koppelGarantieAlgemeen =>
      "A app só lê medições e não envia definições para o seu aparelho. A garantia é com o fabricante; em caso de dúvida, consulte as suas condições de garantia.";
  @override
  String get koppelGarantieMaker =>
      "A app só lê; em caso de dúvida, consulte as suas condições de garantia.";
  @override
  String get koppelGarantieBosch =>
      "A app cria uma única vez uma chave de acesso no seu gateway e não envia mais nenhuma definição. Desligar não retira essa chave do gateway. Em caso de dúvida, consulte as suas condições de garantia.";
  @override
  String get koppelGarantieKostal =>
      "A KOSTAL escreve que qualquer uso indevido põe fim à garantia.";
  @override
  String get koppelGarantieAnker =>
      "A Anker escreve que um uso indevido pode afetar a garantia ou danificar o aparelho.";
  @override
  String get koppelGarantieVictron =>
      "A Victron fornece o Modbus TCP tal como está, gratuitamente e sem garantia.";
  @override
  String get koppelGarantieFritz =>
      "A AVM não dá garantia sobre esta interface e pode alterá-la sem aviso.";
  @override
  String get koppelGarantieSunStrong =>
      "A SunStrong escreve que usa esta interface por sua conta e risco e que a SunStrong não assume qualquer responsabilidade.";
  @override
  String get koppelGarantieHomevolt =>
      "A Tibber escreve que não garante estabilidade, ajuda nem compatibilidade para integrações como esta.";
  @override
  String get koppelGarantieOpenDtu =>
      "O OpenDTU escreve que usa esta interface por sua conta e risco e que ela pode mudar.";
  @override
  String get vKoppelDruk =>
      "O dispositivo responde, mas neste momento não dá dados. Talvez esteja a arrancar. Tente de novo daqui a um minuto.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "O servidor da $merk pede à app para esperar. Tente de novo daqui a um quarto de hora.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "O servidor da $merk está a dar um erro neste momento. Não há nada que possa fazer. Tente de novo mais tarde.";
  @override
  String get vKoppelKaartOnbekend =>
      "O dispositivo dá uma resposta que a app não conhece. Toque aqui para o testar de novo.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Esta não é a unidade principal do seu sistema EcoFlow. Escreva o endereço IP da unidade principal.";
  @override
  String get vKoppelFritzGeenMeter =>
      "A sua FRITZ!Box responde, mas neste momento não vê nenhum FRITZ!Smart Energy 250. Está ligado e registado na sua FRITZ!Box?";
  @override
  String get vKoppelGeenVerseMeting =>
      "O dispositivo responde, mas neste momento não tem uma medição recente. Veja na app do dispositivo se ainda está a medir.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Dias contados: $n de $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Os seus painéis produzem cerca de ${percent(pct)} do que a app espera. É invulgarmente alto. O número de painéis e a potência por painel estão certos?";
  @override
  String get vWaakhondGrens =>
      "Indicou um limite para o que pode injetar na rede. Em dias de sol, esse limite pode travar os seus painéis. Nesse caso, uma produção mais baixa é normal.";
  @override
  String get vCsvLeeg =>
      "Ainda não há ciclos no seu registo. Por isso, ainda não há nada para partilhar.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} de $year';
  @override
  String get perMaand =>
      'Mês a mês';
  @override
  String get perMaandTelefoon =>
      'Estes são os ciclos deste telemóvel.';
  @override
  String perMaandEerder(String sinds) =>
      'A app já não sabe o mês dos ciclos mais antigos. Contam em «$sinds».';
  @override
  String eersteBeurt(String maand) =>
      'Primeiro ciclo: $maand';
  @override
  String get balkonOvernemen =>
      'Tenho este kit';
  @override
  String get balkonOvernemenUitleg =>
      'A app passa a planear os seus aparelhos com o sol deste kit.';
  @override
  String klokVerzetOp(String datum) =>
      'A $datum muda a hora. Veja aqui outra vez nesse dia: a hora pode ser outra.';
  @override
  String meldTijdTip(String tijd) =>
      'Costuma ligar os aparelhos por volta ${_das(tijd)}. A notificação pode chegar pouco antes.';
  @override
  String meldTijdZet(String tijd) =>
      'Pôr a notificação ${_as(tijd)}';
  @override
  String get nachtMeten =>
      'Calcular com o contador';
  @override
  String get nachtMetenUitleg =>
      'Leia o contador quando se deitar e quando se levantar, com as casas decimais. Nessas horas não ponha a máquina de lavar roupa nem a de loiça a trabalhar e não carregue o carro. Há duas leituras? Some-as.';
  @override
  String get nachtStandAvond =>
      'Leitura ao deitar';
  @override
  String get nachtStandOchtend =>
      'Leitura ao levantar';
  @override
  String get nachtUren =>
      'Horas entre as duas';
  @override
  String nachtUitkomst(String watt) =>
      'A sua casa gasta então cerca de $watt.';
  @override
  String get nachtKanNiet =>
      'Isto não pode estar certo. Verifique as leituras e as horas.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Por isso começa por volta ${_das(echt)} e não no melhor momento, por volta ${_das(best)}.";
  @override
  String aiStapPrecies(String tijd) =>
      "Se fizer a programação ${_as(tijd)}, começa mesmo no melhor momento.";
  @override
  String aiMorgenAan(String tijd) =>
      'Ligue amanhã ${_as(tijd)}.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Hoje não há nenhum momento para: $namen.' : 'Amanhã não há nenhum momento para: $namen.'} Não quer nada planeado entre ${_a(van)} e ${_a(tot)}.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: hoje com a sua bateria, a partir ${_das(tijd)}" : "$name: amanhã com a sua bateria, a partir ${_das(tijd)}";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Agora sobram $kw\u00A0kW, o suficiente para: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Os preços por hora aqui são uma previsão (última atualização: $tijd). De momento não há nenhuma mais recente, por isso os preços podem ser diferentes.";
  @override
  String backupLogBestand(String bestand) =>
      "Faltam entradas mais antigas? Então escolha «$bestand». É de antes de o registo ficar danificado.";
  @override
  String get logBeschadigd =>
      "Uma parte do seu registo estava danificada e não se conseguiu ler. Por isso, podem faltar aqui entradas mais antigas. A partir de agora, a app continua a contar normalmente.";
  @override
  String get opbrengstTitelDag =>
      "Introduzir a produção dos seus painéis";
  @override
  String get opbrengstVraagDag =>
      "Quantos kWh mostra a app do inversor para este dia?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Nesse dia, a app previa $verwacht. É uma grande diferença. O número e o dia estão certos? Então toque mais uma vez em «$knop».";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "A app prevê agora ${percent(pct)} a menos. Isso vem das suas respostas a «$vraag»."
      : "A app prevê agora ${percent(pct)} a mais. Isso vem das suas respostas a «$vraag».";
  @override
  String get tipLijnLijst =>
      "Num dia quente e com sol, estenda a roupa lá fora em vez de usar a máquina de secar.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "Nas horas medidas, a app previa $kwh de sol.";
  @override
  String csvBereik(int dagen) =>
      "O ficheiro contém os seus ciclos dos últimos $dagen dias.";
  @override
  String bespaardBekend(String bedrag) =>
      "Poupado nos ciclos com preço conhecido: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Horas fixas sem energia';
  @override
  String get stroomuitvalHint =>
      'A energia é cortada segundo um horário? Indique as horas.';
  @override
  String get stroomuitvalUitleg =>
      'Em sua casa a energia é cortada segundo um horário? Indique aqui essas horas. A app não planeia nada nessas horas, nem no quarto de hora antes e depois. O horário muda? Altere-o aqui, porque a app não o vai buscar.';
  @override
  String get stroomuitvalDagen =>
      'Em que dias?';
  @override
  String get stroomuitvalNacht =>
      'Passa da meia-noite? Escolha então o dia em que começa.';
  @override
  String get stroomuitvalGeenDag =>
      'Escolha pelo menos um dia.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: a energia falha antes do início. O temporizador pode perder a definição. É melhor defini-lo depois das $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Segundo o seu horário, a energia é cortada nas horas de sol ($uren). Por isso a app não planeia nada nessa altura.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Hoje não há momento para: $namen. A app não planeia nada nas suas horas sem energia ($uren).'
          : 'Amanhã não há momento para: $namen. A app não planeia nada nas suas horas sem energia ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Sem energia segundo o seu horário: $uren.';
}

/// "às 13:00" but "à 01:00": one o'clock takes the singular article.
bool _one(String t) => t.startsWith('01:') || t.startsWith('1:');
String _as(String t) => _one(t) ? 'à $t' : 'às $t';
String _asCap(String t) => _one(t) ? 'À $t' : 'Às $t';
String _das(String t) => _one(t) ? 'da $t' : 'das $t';
String _dasCap(String t) => _one(t) ? 'Da $t' : 'Das $t';
String _a(String t) => _one(t) ? 'a $t' : 'as $t';

/// X7: [t] is a bare clock time ("05:15"), not a phrase that brings
/// its own preposition ("ontem às 05:15").
bool _isClock(String t) =>
    t.isNotEmpty && t.codeUnitAt(0) >= 0x30 && t.codeUnitAt(0) <= 0x39;
