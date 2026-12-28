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

/// Spanish plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.es, n, one: one, other: other);

/// Español (España). Informal "tú", as in most Spanish consumer apps.
/// Appliances are "programadas" ("Fin en … h", "Inicio en … h", as on
/// Spanish washing-machine displays); "op eigen zon" is "con tu sol".
class StringsEs extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Solo hay sol en las horas en que la app no planifica nada ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Probablemente no hará mucho más sol ${isToday ? 'en los próximos días' : 'en los días siguientes'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Termo: deja que caliente en tus horas baratas ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Termo: deja que caliente en las horas más baratas ($window).";
  @override
  String get boilerZonderPanelen =>
      "Termo: deja que caliente en las horas más baratas.";
  @override
  String get boilerVoetZonderPanelen =>
      "No pongas el termo por debajo de 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "El inicio ha cambiado: se ha cancelado tu notificación de ${_las(tijd)}.";
  @override
  String get pHerinneringMislukt =>
      "No se ha podido programar el recordatorio. Vuelve a intentarlo.";
  @override
  String get pHeroAllesGeregeld =>
      "Todo listo por hoy.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Recuérdamelo mañana a ${_las(tijd)}";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Recibirás una notificación mañana a ${_las(tijd)}.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: aún falta demasiado para programarlo. Hazlo mañana a partir de ${_las(tijd)}.';
  @override
  String get fSpecialAlVoorbij =>
      "Esa hora de fin ya ha pasado hoy. Elige una hora más tarde.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Con $scheme, la electricidad que viertes vale más o menos lo mismo que la que usas tú. La hora importa entonces sobre todo por el sol, no por tu dinero. Las horas de sol se mantienen.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Con $scheme recibes por la electricidad que viertes una tarifa fija más alta que el precio de la red. Usarla en casa no ahorra dinero, hasta que termine ese régimen.";
  @override
  String get terugleverenLevertNiets =>
      "Aquí no recibes nada por la electricidad que viertes a la red. Cada kWh que usas en casa ahorra el precio completo.";
  @override
  String get terugleverenMinder =>
      "Aquí recibes por la electricidad que viertes menos de lo que cuesta la de la red. Así que usarla en casa compensa.";
  @override
  String get terugkoopEigen =>
      "Aquí la compensación por la electricidad vertida está en tu propio contrato con tu comercializadora. Introdúcela con tus precios ($instellingen → $stroomEnPrijs) y la app mostrará cuánto vale usar tu propia electricidad.";
  @override
  String get regelPiekNetbedrijf =>
      "Una parte de tu coste de red depende de cuánta electricidad usas a la vez. Tu distribuidora decide cómo se mide. Muchos aparatos grandes a la vez suelen encarecerla.";
  @override
  String get regelPiekBlokken =>
      "Una parte de tu coste de red depende de tu potencia acordada por bloque horario. Es la media de tus cinco cuartos de hora más altos por bloque, medidos de octubre a septiembre. Si la superas, pagas un extra por el exceso. Muchos aparatos grandes a la vez la encarecen. Puedes pedir a tu distribuidora que cambie tu potencia acordada.";
  @override
  String get piekNotitieAlgemeen =>
      "Uno tras otro, no a la vez: así tu consumo más alto sigue bajo, y con él una parte de tu coste de red.";
  const StringsEs();

  @override
  String get zonnig => 'Soleado';
  @override
  String get wisselend => 'Sol y nubes';
  @override
  String get weinigZon => 'Poco sol';

  @override
  String get vandaag => 'Hoy';
  @override
  String get morgen => 'Mañana';
  @override
  String get besteMoment => 'Sol en tus placas';

  @override
  String get deelKnop => 'Compartir con tu hogar';
  @override
  String get deelOnderwerp => 'Plan solar de SunMoment';
  @override
  String get deelVoet =>
      'Estimación basada en la previsión del tiempo, vía SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Soleado' : 'Sol y nubes'} ${isToday ? 'hoy' : 'mañana'}, '
      'mejor momento: $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: enciende ahora, termina hacia ${_las(klaar)}.'
      : '$naam: empieza a ${_las(start)}, termina hacia ${_las(klaar)}.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      'No hay buen momento para los electrodomésticos grandes '
      '${isToday ? 'hoy' : 'mañana'}.';
  @override
  String get geenVerwachting =>
      'Aún no hay previsión para este día. Vuelve a mirar más tarde.';
  @override
  // Neutral on purpose: in winter a sunnier day may not come for weeks.
  String get bewaarDeWas =>
      'Si no puede esperar, funcionará sobre todo con electricidad de la red. Si puedes, elige el programa eco: gasta menos electricidad.';

  @override
  String weekdagKort(int weekday) =>
      const ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'lunes',
        'martes',
        'miércoles',
        'jueves',
        'viernes',
        'sábado',
        'domingo',
      ][weekday - 1];
  @override
  String get komendeDagen => 'Próximos días';
  @override
  String get besteLabel => 'mejor';
  @override
  String get weekOnzeker => 'Cuanto más lejos, menos seguro.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Deja la colada para ${isTomorrow ? 'mañana' : 'el ${weekdagLang(weekday)}'}: '
      'habrá más sol, en la franja $venster '
      '(${onzeker ? 'aún no es seguro' : 'estimación'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Probablemente no hará mucho más sol '
      '${isToday ? 'en los próximos días' : 'en los días siguientes'}. Si la '
      'colada no puede esperar, ${isToday ? 'hoy' : 'mañana'} en la franja '
      '$venster es tu mejor opción (en parte con tu propio sol).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Deja la colada para el ${weekdagLang(weekday)}${onzeker ? ' (aún no es seguro)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Mejor opción: $venster';
  @override
  String get kanaalWeek => 'Mejor día para la colada (invierno)';
  @override
  String get kanaalWeekUitleg =>
      'El domingo por la tarde: cuál es el mejor día de la semana para la colada, en la mitad más oscura del año';
  @override
  String weekTitel(int weekday) =>
      'Mejor día para la colada: el ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Más sol en la franja $venster. Aún no es seguro: mira la app esa mañana.';
  @override
  String get weerdata =>
      'Datos meteorológicos: Deutscher Wetterdienst (DWD), modelo global ICON, licencia CC BY 4.0, convertidos por SunMoment en archivos meteorológicos propios (Bunny.net). En Android, a veces como reserva vía Bright Sky. Para algunos lugares también DMI (HARMONIE DINI) y ECMWF (IFS open data), licencia CC BY 4.0, y en Estados Unidos NOAA (HRRR). Convertidos en energía solar por SunMoment. Año solar típico por lugar: PVGIS, © Unión Europea.';
  @override
  String get opnieuw => 'Reintentar';
  @override
  String get brandveilig =>
      'Por seguridad, mejor no pongas en marcha electrodomésticos mientras duermes o estás fuera de casa. Programa el inicio solo si es seguro para tu electrodoméstico. Ten un detector de humo que funcione.';
  @override
  String get teZonnig => 'Previsión demasiado soleada';
  @override
  String get klopte => 'Más o menos bien';
  @override
  String get teSomber => 'Previsión demasiado gris';
  @override
  String get bedanktKalibratie => 'Gracias. La previsión se ajustará.';
  @override
  String get batterijNotitie =>
      'Con una batería doméstica, el momento importa menos: tu batería ya guarda lo que sobra.';
  @override
  String get stekkerbatterijNotitie =>
      'Con una batería enchufable, elegir el momento sigue mereciendo la pena: al calentar, la lavadora y el lavavajillas consumen mucho más de lo que da la batería.';
  @override
  String get capaciteitNotitie =>
      'Uno detrás de otro, no a la vez: así tu pico para la tarifa de capacidad (Flandes) se mantiene bajo.';
  @override
  String get piekNotitie =>
      'Uno tras otro, no a la vez: así tu pico más alto del mes sigue bajo.';
  @override
  String verouderdeData(String tijd) =>
      'Sin conexión. Última previsión: $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Aún no hay previsión nueva. Última previsión: $tijd.';
  @override
  String get taalEnWeergave => 'Idioma y aspecto';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Una orientación puede tener como máximo $max placas. Quita antes placas de las partes del tejado.';
  @override
  String get taalMeertalig => 'Idioma / Language';
  @override
  String get waarPanelen => '¿Dónde están tus placas?';
  @override
  String get panelenOpDak => 'En el tejado';
  @override
  String get panelenDakStekker => 'Tejado + placas enchufables';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof en el tejado + $plug enchufables, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Tejado';
  @override
  String get stekkerDeel => 'Placas enchufables';
  @override
  String deel(int n) => 'Parte $n';
  @override
  String get geenAutoBoiler => 'Sin coche ni termo';
  @override
  String get omvormerVraag => 'Potencia de tu inversor';
  @override
  String get omvormerUitleg => '¿Cuántos vatios puede dar tu kit? '
      'Lo pone en el inversor o en el manual.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n placa', other: '$n placas');
  @override
  String get timerBereikHint =>
      'Mira hasta dónde llega el número, p. ej. 24 h.';
  @override
  String get checkGeplandUit =>
      'No hay notificación de la mañana programada: está desactivada. '
      'Actívala en $instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'No hay notificación de la mañana programada: tu teléfono está en una '
      'zona horaria distinta de la de tus placas.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Última actualización automática: $tijd. Hace demasiado tiempo: '
      'Android está frenando la app.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: inicio programado';
  @override
  String get alleenStekker => 'Solo placas enchufables';
  @override
  String get stekkerStand => '¿Cómo están colocadas?';
  @override
  String get dakRechtop => 'En vertical (90°)';
  @override
  String heroStraks(String naam, String tijd) =>
      'Más tarde: $naam a ${_las(tijd)}';
  @override
  String get heroAllesAan => 'Todo en marcha. Lo demás va solo.';
  @override
  String get statusStraks => 'Más tarde';
  @override
  String get statusVoorbij => 'Ya pasó';
  @override
  String boilerKlok(String from, String to) =>
      'Termo: pon el reloj programador de $from a $to. Ese horario sirve para las próximas semanas.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Termo: pon ahora el reloj programador de $from a $to.'
      '${clockChanged ? ' Ha cambiado la hora (horario de verano o invierno).' : ''}';
  @override
  String get boilerKlokIngesteld => 'Hecho';
  @override
  String get boilerKlokSeizoen =>
      'Termo: muy poco sol estas semanas. Deja que caliente de noche.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Hoy hay sol suficiente.' : 'Mañana habrá sol suficiente.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Algo de sol para el termo ${today ? 'hoy' : 'mañana'}: el resto viene de la red.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Queda poco sol para el termo ${today ? 'hoy' : 'mañana'}: usa electricidad de la red.';
  @override
  String stapVan(int n, int total) => 'Paso $n de $total';
  @override
  String besparingKop(String amount) => 'Unos $amount al año';
  @override
  String get besparingModelKort =>
      'A partir de 2027, si la lavadora, el lavavajillas y la secadora '
      'funcionan con tu propia energía solar (hogar medio).';
  @override
  String get besparingModelExtra =>
      'Con un termo eléctrico o un coche eléctrico pueden ser '
      '40⁠–⁠370 € al año.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'La lavadora, el lavavajillas y la secadora juntos pueden trasladar unos '
      '$kwh kWh al año a las horas de sol. Un kWh que usas '
      'tú vale unos $gap más que uno que viertes a la red.';
  @override
  String get besparingAlgemeenExtra =>
      'Con un termo eléctrico o un coche eléctrico puede ser mucho más.';
  @override
  String get wattPerPaneelKort =>
      'Vatios por placa (en tu presupuesto, p. ej. 430)';
  @override
  String get codeGekopieerd => 'Código copiado.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "El widget forma parte de la versión completa.";
  @override
  String get beurtenVolledig =>
      "Llevar la cuenta de tus ciclos forma parte de la versión completa.";
  @override
  String get autoBoilerVolledig =>
      "El coche y el agua caliente forman parte de la versión completa.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Fin de la prueba: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Después ya no llegan notificaciones.";
  @override
  String get meldingenVolledig =>
      'Las notificaciones forman parte de la versión completa.';
  @override
  String panelenNaar(bool north) => north
      ? 'Ahora las placas miran al norte, como es habitual en este lugar.'
      : 'Ahora las placas miran al sur, como es habitual en este lugar.';
  @override
  String avondmeldingAan(String hhmm) =>
      'La notificación de la noche ya está activada ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'ayer a ${_las(tijd)}';

  @override
  String get wasmachine => 'Lavadora';
  @override
  String get vaatwasser => 'Lavavajillas';
  @override
  String get wasdroger => 'Secadora';

  @override
  String eindtijd(String tijd) => 'Programa la hora de fin a ${_las(tijd)}';
  @override
  String startOm(String tijd) => 'Enciende a ${_las(tijd)}';
  @override
  String get momentVoorbij =>
      'Demasiado tarde para un ciclo entero con sol.';
  @override
  String get zetNuAan => 'Enciende ahora';
  @override
  String get geenApparaten =>
      'Elige en $instellingen → $grpApparaten qué electrodomésticos planificar.';
  @override
  String get drogerNaThuiskomst =>
      'Solo planificamos la secadora cuando hay alguien en casa. Según tus ajustes, no hay nadie en casa en la parte más soleada del día.';
  @override
  String get alleenAlsThuis =>
      'Solo planificamos estos electrodomésticos cuando hay alguien en casa. Según tus ajustes, no hay nadie en casa en la parte más soleada del día.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Aún es pronto para programar. Hazlo mañana, a partir de ${_las(tijd)}.'
      : 'Aún es pronto para programar. Hazlo a partir de ${_las(tijd)}.';
  @override
  String get timerMorgenochtend =>
      'Aún es pronto para programar. Hazlo mañana por la mañana.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0hora', other: '$h\u00A0horas');
    // Review 24: a half hour in words, as NL, EL and AR do.
    if (h == 0) return 'media hora';
    return '$h,5\u00A0horas';
  }

  @override
  String urenKort(int h) => '$h h';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'El mejor momento para tus aparatos';
  @override
  String get welkomUitleg =>
      "Por la mañana, la app te dice cuándo poner tu aparato o con cuántas horas de retraso programarlo. Si tienes placas solares, en un día soleado funciona entonces con tu propio sol: la electricidad de tus propias placas. Si tienes horas baratas, la app te las indica.";
  @override
  String get welkomAutoBoiler => "También sirve para tu coche eléctrico y el agua caliente.";
  @override
  String get besparingModel =>
      'A partir de 2027, un hogar medio con placas solares ahorra unos '
      '10⁠–⁠70 € al año (estimación) si pone la lavadora, el '
      'lavavajillas y la secadora con su propia energía solar. Con un termo '
      'eléctrico o un coche eléctrico pueden ser 40⁠–⁠370 € al '
      'año.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'La lavadora, el lavavajillas y la secadora juntos pueden trasladar unos '
      '50⁠–⁠220 kWh al año a las horas de sol. Un kWh que usas '
      'tú vale unos $gap más que uno que viertes a la red. Son unos $perYear '
      'al año. Con un termo eléctrico o un coche eléctrico puede ser mucho '
      'más.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amount €',
    Currency.chf => 'CHF $amount',
    Currency.gbp => '£$amount',
    Currency.dkk => 'DKK $amount',
  };
  @override
  String get besparingZonderBedrag =>
      'La lavadora, el lavavajillas y la secadora juntos pueden trasladar unos '
      '50⁠–⁠220 kWh al año a las horas de sol. Lo que eso '
      'ahorra depende de la diferencia entre lo que pagas por la luz y lo que '
      'te pagan por la electricidad que viertes a la red.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Con el régimen antiguo ($scheme), la electricidad que viertes a la red '
      'se compensa con la que tomas de ella. Usar el sol ahorra entonces poco '
      'en tu factura, hasta que termine ese régimen.';
  @override
  String oudeRegelingVraag(String scheme) =>
      '¿Sigues con el régimen antiguo ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Ya no admite instalaciones nuevas. Actívalo si tu instalación todavía está acogida: entonces la app lo tiene en cuenta.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Activado: la app ya no da consejos de dinero, porque con este régimen la hora cambia poco tu factura. Las horas de sol siguen.';
  @override
  String get land => 'País';
  @override
  String get plaats => 'Localidad';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Países Bajos',
    Country.be => 'Bélgica',
    Country.de => 'Alemania',
    Country.at => 'Austria',
    Country.ch => 'Suiza',
    Country.li => 'Liechtenstein',
    Country.lu => 'Luxemburgo',
    Country.gb => 'Reino Unido',
    Country.fr => 'Francia',
    Country.dk => 'Dinamarca',
    Country.world => 'Otro país',
  };

  @override
  String get stap1Titel => '¿Dónde están tus placas?';
  @override
  String get stap1Uitleg => "Para el tiempo y los precios de la luz de tu zona. Sin dirección, sin GPS: basta una localidad cercana.";
  @override
  String get weerdataKort =>
      'Tiempo: DWD (CC BY 4.0), convertido en energía solar por SunMoment.';
  @override
  String get opbrengstLink =>
      '¿Acierta la estimación? Introduce la producción de ayer';
  @override
  String get ritmeVraag => '¿Con qué frecuencia quieres una notificación?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Unas 2 veces por semana',
        NudgeRhythm.some => 'Unas 3 veces por semana',
        NudgeRhythm.every => 'Cada día de sol',
      };
  @override
  String get ritmeUitleg =>
      'La app elige los días más soleados de entre los próximos. Una sola notificación sirve para todos tus electrodomésticos.';
  @override
  String get meldingSub =>
      'Los días más soleados.';
  @override
  String startRond(String tijd) => 'Arranca hacia ${_las(tijd)}';
  @override
  String get thuiskomVraag => '¿A qué hora suele volver alguien a casa?';
  @override
  String get thuiskomWisselt => 'Depende';
  @override
  String get thuiskomAnderUur => 'Otra hora…';
  @override
  String get thuiskomUitleg =>
      'Así la colada está lista cuando llegas, todavía con sol. La secadora solo funciona cuando hay alguien en casa.';
  @override
  String proefNog(int days) => _plural(days, one: 'Prueba gratuita: queda $days día', other: 'Prueba gratuita: quedan $days días');
  @override
  String proefEindigtOm(String tijd) =>
      "Prueba gratuita: termina hoy a ${_las(tijd)}";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Prueba gratuita: termina mañana a ${_las(tijd)}";
  @override
  String get proefVoorbijTitel => 'Tu prueba gratuita ha terminado';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Comprar' : 'Comprar por $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "¿Ya lo compraste? Restaura tu compra.";
  @override
  String get gekocht => 'Comprado. Gracias por tu apoyo.';
  @override
  String get koopMislukt =>
      'La compra no se ha completado. Inténtalo más tarde.';
  @override
  String get koopWacht =>
      'Tu pago todavía se está procesando. Puede tardar un poco.';
  @override
  String get winkelWeg =>
      'Ahora no se puede conectar con Play Store. Abre Play Store, comprueba que has iniciado sesión y vuelve a intentarlo.';
  @override
  String get geenAankoop =>
      "No se ha encontrado ninguna compra en esta cuenta de Google. ¿Compraste con otra cuenta? Elige esa cuenta en Play Store y vuelve a intentarlo.";
  @override
  String get huisTitel => 'Hogar';
  @override
  String get huisUitleg =>
      'Conecta los teléfonos de tu casa. Así la tarjeta de la semana cuenta los ciclos con sol propio de todos y ves lo que otra persona ya ha puesto en marcha. Todo va cifrado: nosotros no podemos leerlo.';
  @override
  String get huisStart => 'Mostrar mi código';
  @override
  String get huisCodeUitleg =>
      'Envía este código al otro teléfono e introdúcelo allí en $instellingen → $grpApp → $huisTitel → $huisHebCode. No se lo des a nadie más: con el código se ven tu lugar y tus ajustes, y se puede cambiar lo compartido.';
  @override
  String get huisCodeDelen => 'Compartir código';
  @override
  String get huisHebCode => 'Tengo un código';
  @override
  String get huisCodeVeld => 'Código de tu hogar';
  @override
  String get huisCodeFout =>
      'Este código no es válido. Toca «$huisScan» y apunta la cámara al código QR del otro teléfono, o copia el código completo y toca «$huisPlakken».';
  @override
  String get huisCodeEigen =>
      'Este es el código de este teléfono. Escribe el código del otro teléfono.';
  @override
  String get huisKoppelenMislukt =>
      'No se ha podido conectar. Comprueba la conexión a internet y vuelve a intentarlo.';
  @override
  String get huisGeenCodeOpKlembord =>
      'No hay ningún código de hogar en el portapapeles. Copia el código completo y vuelve a pegarlo.';
  @override
  String get huisBezigBijwerken =>
      'Actualizando…';
  @override
  String get huisPlakken => 'Pegar';
  @override
  String get huisKoppelen => 'Conectar';
  @override
  String get huisWelGekoppeld => 'Conectado.';
  @override
  String get huisOntkoppelen => 'Desconectar';
  @override
  String get huisOntkoppelenVraag =>
      '¿Desconectar? Los otros teléfonos ya no verán tus ciclos. Lo que ya ha llegado se queda.';
  @override
  String get huisNietGekoppeld => 'No conectado';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: código para conectar';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Aún no está conectado. Comparte el código con el otro teléfono.'
      : 'Conectado con ${_plural(others, one: 'otro teléfono', other: '$others teléfonos más')}';
  @override
  String huisLaatst(String when) => 'Última actualización: $when';
  @override
  String huisBericht(String code) =>
      'Conecta tu SunMoment con el mío: $instellingen → $grpApp → $huisTitel → $huisHebCode. No compartas este código con nadie más.\n\n$code';
  @override
  String zonweekSamen(int runs) => 'Juntos: $runs× con tu sol esta semana';
  @override
  String get widgetProefVoorbij => 'Prueba terminada · abre SunMoment';
  @override
  String get volledigTitel => 'SunMoment versión completa';
  @override
  String get eenmalig => 'Un solo pago, sin suscripción.';
  @override
  String get geenPlaatsGevonden =>
      'No se ha encontrado ninguna localidad. Prueba con una ciudad más grande cercana.';
  @override
  String get schattingBewolking =>
      'Aquí nuestra fuente meteorológica no mide la luz del sol. Calculamos el sol a partir de las nubes, así que es menos preciso.';
  @override
  String get aantalPanelen => 'Número de placas';
  @override
  String get richting => '¿Hacia dónde miran las placas?';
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
    'Noreste',
    'Este',
    'Sureste',
    'Sur',
    'Suroeste',
    'Oeste',
    'Noroeste',
  ];
  @override
  String get tweedeKant => '¿Hacia dónde mira el segundo lado?';
  @override
  String get meerDakvlakken => 'Placas en más de una orientación';
  @override
  String get meerDakvlakkenUitleg =>
      'Por ejemplo este y oeste, o un tejado plano y uno inclinado.';
  @override
  String dakvlak(int n) => 'Parte del tejado $n';
  @override
  String get dakvlakToevoegen => 'Añadir parte';
  @override
  String get dakvlakWeghalen => 'Quitar parte';
  @override
  String get weergave => 'Aspecto';
  @override
  String get themaSysteem => 'Igual que el teléfono';
  @override
  String get themaLicht => 'Claro';
  @override
  String get themaDonker => 'Oscuro';
  @override
  String get verdelingVraag => '¿Cuántas placas hay en cada lado?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 ${_plural(n1, one: 'placa', other: 'placas')} · '
      '$kant2: $n2 ${_plural(n2, one: 'placa', other: 'placas')}';
  @override
  String get soortDak => 'Tipo de tejado';
  @override
  String get dakSchuin => 'Inclinado (${approx('35°')})';
  @override
  String get dakPlat => 'Plano (${approx('12°')})';
  @override
  String get dakSteil => 'Muy inclinado (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Si lo rellenas, la app calcula con más precisión para tus placas. ¿Cuántos kWh produjeron el año pasado? Lo encuentras en la app de tu inversor.';
  @override
  String get jaarOpbrengstKort => 'Producción del año pasado (opcional)';
  @override
  String get jaarOpbrengstFout =>
      'Escribe un número entero, por ejemplo 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Es una cifra poco habitual para estas placas. Revisa el número de ceros.';
  @override
  String get batterijVraag => '¿Tienes una batería para tu energía solar?';
  @override
  String get batterijNee => 'No';
  @override
  String get batterijThuis => 'Batería doméstica';
  @override
  String get batterijStekker => 'Batería enchufable';
  @override
  String get batterijStekkerUitleg => '¿Tienes las dos? Elige las dos.';
  @override
  String get stap3Titel => '¿Qué electrodomésticos quieres poner con el sol?';
  @override
  String get timerVraag => '¿Cómo se programa tu lavadora?';
  @override
  String get timerVraagVaatwasser => '¿Cómo se programa tu lavavajillas?';
  @override
  String get zelfdeTimerVaatwasser =>
      'El lavavajillas se programa igual que la lavadora';
  @override
  String get timerVraagDroger => '¿Cómo se programa tu secadora?';
  @override
  String get zelfdeTimerDroger =>
      'La secadora se programa igual que la lavadora';
  @override
  String get eigenApparaatToevoegen => 'Añadir otro aparato';
  @override
  String get eigenApparaatAanpassen => 'Tu propio aparato';
  @override
  String get eigenVoorbeelden => 'Elección rápida:';
  @override
  String get eigenNaam => 'Nombre';
  @override
  String get eigenNaamHint => 'P. ej. panificadora';
  @override
  String get eigenVermogen =>
      '¿Cuántos vatios? Mira la etiqueta del aparato.';
  @override
  String get eigenDuur => '¿Cuánto tiempo funciona?';
  @override
  String get eigenPiekDuur => '¿Cuánto dura la parte que más consume?';
  @override
  String get eigenPiekVraag => '¿Cuándo consume más?';
  @override
  String get eigenPiekGelijk => 'Más o menos igual todo el rato';
  @override
  String get eigenPiekBegin => 'Sobre todo al principio (al calentar)';
  @override
  String get eigenTimerVraag => '¿Cómo se programa?';
  @override
  String get eigenWegVraag => '¿Puede funcionar sin nadie en casa?';
  @override
  String get eigenNietVoor =>
      'No para estufas, placas de cocina, freidoras ni planchas: no deben funcionar sin nadie al lado.';
  @override
  String get weghalen => 'Quitar';
  @override
  String get wijzigingenBewaren => '¿Guardar los cambios?';
  @override
  String get weggooien => 'Descartar';
  @override
  String get voorbeeldEbike => 'Batería de e-bike';
  @override
  String get voorbeeldOntvochtiger => 'Deshumidificador';
  @override
  // Spanish style: no separator in four-digit numbers, a space above.
  String watt(int w) =>
      '${w >= 10000 ? '${w ~/ 1000} ${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0hora', other: '$h\u00A0horas');
    final ms = _plural(m, one: '$m\u00A0minuto', other: '$m\u00A0minutos');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs y $ms';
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
  String get timerKlaarOver => 'Fin en … h';
  @override
  String get timerStartOver => 'Inicio en … h';
  @override
  String get timerEindtijd => clockTexts('Hora de fin (p. ej. termina a las 14:00)');
  @override
  String get timerGeen => 'Sin temporizador';
  @override
  String get timerBereik => '¿Hasta cuántas horas se puede programar?';
  @override
  String get thuisVraag =>
      '¿Suele haber alguien en casa de día para encender los electrodomésticos?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Sí: la app elige el momento más soleado del día para cada '
          'electrodoméstico. Lo enciendes tú o lo programas. La secadora '
          'también puede funcionar de día.'
      : 'No: la lavadora y el lavavajillas reciben una hora de programación, '
          'para que funcionen con sol mientras estás fuera. La secadora espera '
          'a que vuelvas: es más seguro estar en casa mientras funciona. Con '
          'la notificación de la noche sabes desde la víspera cómo '
          'programarlos.';
  @override
  String get infoStekkerTitel => '¿Qué son las placas enchufables?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Las placas solares enchufables (o de balcón) son unas pocas placas que '
      'se enchufan directamente a una toma de corriente. ${general ? 'Los vatios permitidos cambian de un país a otro.' : 'Juntas pueden dar como máximo $watts vatios.'}\n\n'
      'En «$omvormerVraag» eliges cuántos vatios puede dar tu kit. ¿Tienes '
      'también placas en el tejado? Entonces eso vale solo para las placas '
      'enchufables, no para el tejado.';
  @override
  String get infoBatterijTitel => '¿Batería doméstica o batería enchufable?';
  @override
  String get infoBatterij =>
      'Batería doméstica: una batería grande (a menudo de 5 a 15 kWh) '
      'que conecta un instalador. Guarda gran parte de tu energía solar del '
      'día.\n\n'
      'Batería enchufable: una batería más pequeña (a menudo de 1 a '
      '3 kWh) que se enchufa directamente a una toma de corriente. Suele dar '
      'como máximo 800 vatios. Los vatios permitidos cambian de un país a otro.\n\n'
      'Puedes tener las dos; en ese caso, elige las dos.\n\n'
      '¿Qué cambia para la app? Con una batería doméstica, el momento importa '
      'menos: la batería ya guarda lo que sobra. Con solo una batería '
      'enchufable, elegir el momento sigue mereciendo la pena: una lavadora '
      'consume unos 2000 vatios al calentar, mucho más de lo que da la '
      'batería.\n\n'
      '¿Corte de luz? Una batería solo mantiene tu casa con luz si se instaló con una conexión de respaldo. Pregunta a tu instalador.';
  @override
  String get infoThuisTitel => '¿Por qué esta pregunta?';
  @override
  String get infoThuis =>
      'Tu respuesta cambia el plan así:\n\n'
      '• Sí: la app elige el momento más soleado para cada electrodoméstico. '
      'Lo enciendes tú o lo programas.\n\n'
      '• No: la lavadora y el lavavajillas reciben una hora de programación, '
      'para que funcionen con sol mientras estás fuera. La app solo planifica '
      'la secadora para cuando estás en casa: es más seguro. Con la '
      'notificación de la noche sabes desde la víspera cómo programarlos.\n\n'
      '• Durante el día, tu nevera, el router y otros aparatos también usan la electricidad solar. '
      'Así queda menos para la lavadora. '
      'Con alguien en casa, ese consumo es mayor: la app calcula unos 400\u00A0vatios; si no, 250\u00A0vatios. '
      'Por eso la app planifica entonces con un poco más de cuidado.';
  @override
  String get auto2Vraag => "¿Cargas también un segundo coche eléctrico en casa?";
  @override
  String get auto2ThuisVraag => "¿Cuándo está el segundo coche en casa durante el día?";
  @override
  String get auto2Uitleg =>
      "El segundo coche recibe el sol que sobra mientras carga el primero. Las horas baratas y el aviso siguen siendo del primer coche.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Segundo coche: pon la intensidad de carga a $amps\u00A0A, de $from a $to. Unos $kwh\u00A0kWh de tu tejado.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Segundo coche: ¿sí está en casa? Entonces de $from a $to a $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Segundo coche: hoy sobra muy poco sol después del primer coche."
      : "Segundo coche: mañana sobrará muy poco sol después del primer coche.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Coche: pon tu cargador o la app del coche a $amps A (intensidad de carga), de $from a $to. Unos $kwh kWh de tu tejado.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'Coche y agua caliente'
          : (car ? 'Coche eléctrico' : 'Agua caliente');
  @override
  String get autoNiet =>
      'Coche: hoy ya no queda sol suficiente. Carga cuando te venga bien.';
  @override
  String get autoVoorbij =>
      'Coche: el sol de hoy ya ha pasado. Carga cuando te venga bien.';
  @override
  String get boilerVoet =>
      "¿Poca agua caliente en invierno? Añade un segundo tramo por la noche. No pongas el termo por debajo de 60\u00A0°C.";
  @override
  String get autoVraag => '¿Cargas un coche eléctrico en casa?';
  @override
  String get autoGeen => 'No';
  @override
  String get auto1Fase => 'Sí, monofásico (1\u00A0fase)';
  @override
  String get auto3Fasen => 'Sí, trifásico (3\u00A0fases)';
  @override
  String get ampVraag =>
      "¿Con cuántos amperios por fase carga tu coche? Elige el valor más bajo entre el coche y el cargador.";
  @override
  String get boilerVraag =>
      '¿Tienes un termo con reloj programador o una bomba de calor con depósito de agua caliente?';
  @override
  String get boilerGeen =>
      "No, o no lo sé";
  @override
  String get boilerElektrisch => 'Termo eléctrico';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Termo solar con apoyo eléctrico';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Bomba de calor (agua caliente) con su propio programa horario";
  @override
  String get ja => 'Sí';
  @override
  String get nee => 'No';
  @override
  String get meldingKnop => 'Avísame los días de sol';
  @override
  String get zonderMelding => 'Ver mi plan';
  @override
  String get verder => 'Siguiente';
  @override
  String get terug => 'Atrás';
  @override
  String get klaar => 'Listo';

  @override
  String get instellingen => 'Ajustes';
  @override
  String get meldingen => 'Notificaciones';
  @override
  String get ochtendmelding => 'Notificación de la mañana';
  @override
  String get tijdOchtendmelding => 'Hora de la notificación de la mañana';
  @override
  String get tijdAvondmelding => 'Hora de la notificación de la noche';
  @override
  String get tijdAvondmeldingUitleg =>
      clockTexts('Elige una hora a partir de las 16:00. Desaparece a medianoche; después el plan está en la app.');
  @override
  String get avondmelding => 'Notificación de la noche: plan de mañana';
  @override
  String get privacyBronnen => 'Privacidad y fuentes';
  @override
  String get privacyTekst =>
      'No necesitas cuenta y la app no nos envía nada que podamos leer. Solo recibimos los mensajes que tú nos envíes.\n\nPara el tiempo, tu teléfono pide él mismo una previsión (datos de servicios meteorológicos como el alemán DWD). La previsión es para tu propio sitio, y la app la combina con tus propias placas, tu tejado y tus aparatos. En todos los países, la app la pide primero a nuestros propios archivos meteorológicos en Bunny.net (una empresa europea). Para que tu ubicación siga siendo privada, allí tu teléfono descarga el tiempo de una región grande. De ella, el propio teléfono elige la previsión para tu sitio, un cuadrado de unos 10\u00A0km. Así nadie sabe dónde vives, y la previsión sigue siendo local. Si nuestros archivos meteorológicos fallan, un teléfono Android la pide a Bright Sky. La app envía entonces tu ubicación, redondeada a una zona de unos 10\u00A0km. Como en cualquier petición por internet, el servicio meteorológico al que pregunta la app ve tu dirección IP.\n\nEn un iPhone o iPad, la app pide el tiempo solo a nuestros propios archivos meteorológicos en Bunny.net, en todos los países.\n\nSi no conectas tu hogar, todos tus ajustes se quedan en tu teléfono. Si conectas tu hogar, tus propios ciclos pasan cifrados por nuestro pequeño script en Bunny.net; nosotros no podemos leerlos. Si conectas tu hogar, también van cifrados los ajustes de tu casa (como tu localidad, tejado, aparatos y contrato), para que alguien de tu hogar pueda adoptarlos con un botón. No podemos leerlos. También va qué aparato marcaste hoy como «Ya hecho». Eso nunca cuenta como ahorro.\n\nCon una tarifa dinámica, tu teléfono también descarga de Bunny.net el archivo de precios de tu zona de precios. En Australia (salvo Australia Occidental y el Territorio del Norte) es el archivo de tu región del NEM. En Dinamarca, si eliges tu distribuidora, descarga también su archivo de tarifas. Tu localidad no se envía. En cada petición, también en Android, el servicio ve tu dirección IP, como en cualquier web.';
  @override
  String get privacyTekstKoppelen =>
      "Si conectas un contador, un inversor o una batería, tu teléfono los lee solo mientras la app está abierta: normalmente directamente en tu propio wifi, en unas pocas marcas a través del servicio del fabricante, con una clave que creas tú allí. Esa clave solo va a ese fabricante, no a nosotros. Si también conectas tu hogar, la dirección del aparato (sin clave) y sus mediciones viajan cifradas.";
  @override
  String get privacyVerklaring => 'Política de privacidad completa';
  @override
  String get ossLicenties => 'Licencias de código abierto';
  @override
  String get weerdataLicentie => 'Licencia de los datos meteorológicos (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Las notificaciones de SunMoment están desactivadas. Actívalas en los ajustes de la app.';

  @override
  String klaarRond(String tijd) => 'termina hacia ${_las(tijd)}, cuando vuelvas';

  @override
  String get gedaan => 'En marcha';
  @override
  String get widgetMeerApparaten => 'Más aparatos';
  @override
  String mijlpaal(int n) =>
      'Todo un logro: tu ciclo número $n con tu propia energía solar.';
  @override
  String zonweek(int n) => n == 0
      ? 'Aún ningún ciclo con tu sol esta semana'
      : '$n× con tu sol esta semana';
  @override
  String get huisVol =>
      'Este hogar está completo: admite 8 teléfonos. Los teléfonos antiguos que no se desconectaron siguen contando 90 días. ¿No quieres esperar? Toca «$huisNieuweCode» y envía el código nuevo a los demás.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "¿No puedes pagarlo ahora? Usa SunMoment gratis.";
  @override
  String get gratisVragenTitel =>
      "Usar SunMoment gratis";
  @override
  String get gratisVragenUitleg =>
      "Todo el mundo merece aprovechar bien su propio sol o las horas baratas, incluso cuando el dinero escasea durante un tiempo. Cada kWh de tu propia energía solar que usas tú es un kWh que no tomas de la red. Por eso también puedes usar SunMoment gratis. Lo tienes todo en este teléfono, sin tener que dar explicaciones.";
  @override
  String get gratisVragenUitleg2 =>
      "¿Más adelante te va mejor? Siempre podrás comprarlo o dejar una propina ($instellingen → $volledigTitel). Así también ayudas a quienes no pueden pagarlo.";
  @override
  String get gratisVragenJa =>
      "Usar gratis";
  @override
  String get gratisGekozen =>
      "Usas SunMoment gratis. Nos alegra contar contigo.";
  @override
  String get gratisGekozenKort =>
      "Usas SunMoment gratis.";
  @override
  String get tochKopen =>
      "Comprar de todos modos";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "¿Puedes comprar SunMoment ahora?";
  @override
  String get gratisVraagTekst =>
      "Llevas un tiempo usando SunMoment gratis. ¿Puedes pagarlo ahora? Con una compra ayudas a que la app siga adelante, y a otras personas que no pueden pagar. Seguir gratis también está bien; entonces no cambia nada.";
  @override
  String get gratisDoorgaan =>
      "Seguir gratis";
  @override
  String get nietMeerVragen =>
      "No volver a preguntar";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Tiempo: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Tiempo: KNMI y servicio meteorológico alemán (DWD)";
  @override
  String get knmiBron => "Fuente: KNMI, CC BY 4.0, modificado";
  @override
  String bronBewerkt(String bron) =>
      "Fuente: $bron, modificado";
  @override
  String weerKortVan(String namen) => 'Tiempo: $namen';
  @override
  String get dmiBron => "Fuente: DMI, CC BY 4.0, modificado";
  @override
  String get ecmwfBron =>
      'Este servicio se basa en datos y productos del European Centre for Medium-Range Weather Forecasts (ECMWF). Fuente: www.ecmwf.int, licencia CC BY 4.0, modificados por SunMoment. El ECMWF no se hace responsable de errores u omisiones en los datos, de su disponibilidad ni de daños derivados de su uso.';
  @override
  String get noaaBron => "Fuente: NOAA (HRRR), modificado";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Elige tu marca";
  @override
  String get koppelMerkNietInProef =>
      "Esta marca no forma parte de esta prueba. La app no la lee. Desconéctala aquí.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment ha desactivado esta marca a distancia, de momento. La app no lee este aparato ahora. En cuanto la marca vuelva a estar activa, seguirá sola; no tienes que hacer nada.";
  @override
  String get koppelNieuwereVersie =>
      "Estas conexiones vienen de una versión más nueva de la app. Actualiza la app para cambiarlas.";
  @override
  String get koppelModbusWaarschuwing =>
      "Lee esto antes de activar Modbus. Modbus no tiene contraseña. Si está activado, cualquier aparato de tu red doméstica, también el de un invitado o uno infectado, puede leer tu inversor y, en muchos modelos, también cambiar sus ajustes. Elige «solo lectura» si tu aparato lo tiene. No abras en tu router ningún puerto hacia este aparato. Si un cargador o un gestor de energía ya usa Modbus, pregunta primero a tu instalador. Vuelve a desactivar Modbus cuando ya no uses la conexión: desconectar en SunMoment no lo hace. ¿Dudas? Déjalo desactivado; la app también funciona sin conexión.";
  @override
  String get koppelModbusZelfAan =>
      "Lo activo yo";
  @override
  String get koppelModbusUit =>
      "Vuelve a desactivar Modbus en tu aparato cuando ya no lo uses.";
  @override
  String get koppelTesterMededeling =>
      "Estás probando una versión de prueba. Esta marca aún no se ha probado en un aparato real. La app solo lee mediciones y no envía ajustes. Si tienes que activar algo en tu aparato, lee primero el aviso de ese paso y vuelve a desactivarlo después de la prueba si no quieres mantenerlo. Nunca desactives una contraseña para esta prueba. Si algo sale mal o tienes dudas: para y escríbenos un correo. Participar es gratis y voluntario; puedes dejarlo cuando quieras.";
  @override
  String get koppelVerslagUitleg =>
      "Con «Enviar informe de prueba» envías a Gala Apps: marca, modelo, firmware, puerto y mediciones redondeadas. Ni dirección IP ni número de serie. También vemos el nombre y la dirección de correo o el número desde el que lo envías. Lo usamos para mejorar la conexión y para dejar constancia de que una marca funciona en un aparato real. Borramos tu mensaje como muy tarde a los 12 meses; guardamos el informe sin tu nombre ni tu dirección. Enviarlo es voluntario; al enviarlo das tu consentimiento. Para retirarlo o borrarlo: escríbenos un correo.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "¿Cómo lo llama tu marca?";
  @override
  String get timerMerkIntro =>
      "De manuales que hemos leído. Toca tu marca.";
  @override
  String timerMerkNaam(String naam) =>
      "En el manual se llama «$naam».";
  @override
  String timerMerkKies(String keuze) =>
      "Elige en la app: «$keuze».";
  @override
  String get timerMerkStapHalf =>
      "Esta máquina se ajusta en pasos de media hora.";
  @override
  String get timerMerkStapUur =>
      "Esta máquina se ajusta en pasos de una hora.";
  @override
  String timerMerkMax(String uren) =>
      "Puedes programarla con hasta $uren de antelación.";
  @override
  String timerMerkMin(String uren) =>
      "El tiempo más corto es $uren.";
  @override
  String get timerMerkBron =>
      "Esto viene del manual o de la página de ayuda de la marca. Otro modelo puede funcionar de otra manera. En ese caso, mira el manual de tu máquina.";
  @override
  String get timerHulpMerkNiet =>
      "¿No está tu marca? Cada marca lo llama de una forma. Mira el manual de tu máquina.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Solo si hay alguien en casa";
  @override
  String get thuisAlleenUit =>
      "Puede funcionar con el temporizador cuando no estás.";
  @override
  String get thuisAlleenAan =>
      "Así solo se planifica cuando hay alguien en casa. Un día que no estás, espera a que vuelvas.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: enciende justo antes de salir. Sol: ${approxPercent(pct)} (al volver a casa ${approxPercent(later)}). Hazlo solo si es seguro para este electrodoméstico.";
  @override
  String zodraThuis(String name) =>
      "$name: enciende en cuanto llegues a casa. Cada hora que pasa hay menos sol.";
  @override
  String get avondMaaktNietUit =>
      "Cuando vuelves a casa, el sol casi se ha ido. Entonces da igual a qué hora enciendas algo.";
  @override
  String get eerderWegHint =>
      "¿Sales antes de casa? Haz que la notificación llegue antes.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: hoy no hay nadie en casa durante el día."
      : "$names: mañana no hay nadie en casa durante el día.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Mañana hay alguien en casa y se prevé sol."
      : "${const ['El lunes', 'El martes', 'El miércoles', 'El jueves', 'El viernes', 'El sábado', 'El domingo'][weekday - 1]} hay alguien en casa y se prevé sol.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "En «$tegel» consta que ${const ['los lunes', 'los martes', 'los miércoles', 'los jueves', 'los viernes', 'los sábados', 'los domingos'][weekday - 1]} hay alguien en casa durante el día.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "¿Estás en casa el fin de semana? Indícalo en «$tegel». Así también planificamos la secadora esos días."
      : "¿Estás en casa el fin de semana? Indícalo en «$tegel». Así esos días también planificamos lo que espera a que haya alguien en casa.";
  @override
  String get weekendInstellen => "Ajustar el fin de semana";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Tu batería enchufable está llena hacia ${_las(tijd)}. Lo que enciendas después funciona con sol que, si no, iría a la red.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Elegido por la app: tu batería enchufable ${kw == null ? '' : 'carga y descarga hasta $kw kW y '}da corriente a tu casa cuando la necesita. Si siempre da la misma cantidad, el momento después de que se llene importa aún más.";
  @override
  String get accuStekkerGrootteVraag =>
      "¿Qué tamaño tiene tu batería enchufable?";
  @override
  String get accuStekkerZonderGrootte =>
      "Sin el tamaño, la app no puede decir cuándo está llena. El tamaño está en la app o el manual de tu batería.";
  @override
  String get accuStekkerHint =>
      "Indica el tamaño y la app te dirá cuándo está llena.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Calculado sin tu batería enchufable. Por eso aquí no hay importe. Indica su tamaño en $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Con tu batería enchufable, el ahorro es cuánto menos toma tu casa de la red que con el mismo ciclo en un momento normal (un inicio entre ${_las(van)} y ${_las(tot)}). La app lo calcula cada media hora, con tu batería.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Los días de sol, tu sol y las horas baratas suelen señalar el mismo momento: hacia el mediodía. Así este plan también te ayuda con una tarifa dinámica.";
  @override
  String voorproefGeld(String money) =>
      "Con tu tarifa, eso vale ${approx(money)} al año.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Con tu tarifa, eso vale ${approx(money)} al año a partir de $year.";
  @override
  String get voorproefZonderKosten =>
      "¿Pagas costes de vertido? Introdúcelos y la app los tiene en cuenta.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'En 4 de cada 5 días, tus placas dieron como mucho un ${percent(pct)} más o menos de lo previsto. Así lo muestran ${_plural(dagen, one: '$dagen día', other: '$dagen días')} que has introducido.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? '¿Cargas un coche eléctrico en casa o tienes un termo? Gastan mucha electricidad. Entonces la app también te dice las horas más baratas para ellos.'
      : boiler
      ? '¿Cargas un coche eléctrico en casa o tienes un termo? Gastan mucha electricidad. Entonces la app también los planifica según tu sol.'
      : '¿Cargas un coche eléctrico en casa? Entonces la app también te dice cuándo es más barato cargar.';
  @override
  String get grootTijdschakelaar =>
      'Programas la hora una sola vez. Ese horario sirve para las próximas semanas.';
  @override
  String kanAltijdBij(String group) =>
      'Siempre puedes cambiarlo en $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Coche: puedes cargar de $from a $to, a $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Cargando tu día…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Desliza la pantalla hacia abajo para volver a intentarlo.";
  @override
  String get verouderdOnlineVervolg =>
      "No tienes que hacer nada: la nueva previsión llegará sola. Hasta entonces, el plan es menos fiable.";
  @override
  String get instellingenOnleesbaarTitel =>
      "No se pueden leer tus ajustes";
  @override
  String get instellingenOnleesbaarTekst =>
      "La app no puede leer tus ajustes ahora. Vuelve a intentarlo. ¿Sigue sin funcionar? Configura la app de nuevo. También puedes enviarnos un informe.";
  @override
  String get opnieuwInstellen =>
      "Configurar de nuevo";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Córcega aún no está incluida. Allí las reglas para la electricidad que viertes a la red son distintas de las de la Francia continental.';
  @override
  String get tariefBandUitleg =>
      'La app calcula tu ahorro con tu precio de las horas baratas de arriba, no con este precio.';
  @override
  String get tariefBandLeeg =>
      'Rellena arriba tu precio de las horas baratas y de las caras.';
  @override
  String get tariefUurUitleg =>
      'Lo que pagas de media por kWh, con impuestos e IVA. O sea, no solo lo que se suma al precio de mercado.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Hasta $jaar incluido aún tenías balance neto. Lo que hiciste entonces solo cuenta para los costes de vertido."
      : "Hasta $jaar incluido aún tenías balance neto. Lo que hiciste entonces no cuenta en dinero.";
  @override
  String get koopPuntAuto => "Cargar el coche en las horas baratas";
  @override
  String get koopPuntKlein => "Cuándo tu electricidad solar basta para cargar y para aparatos pequeños";
  @override
  String get proefNietGestartKort => "Prueba gratuita aún no iniciada";
  @override
  String get proefWachtGoedkeuring =>
      "La prueba gratuita aún está pendiente de aprobación. ¿Es la cuenta de un niño? Entonces su padre o su madre debe aceptarla primero en su propio dispositivo. No pagas nada por ella.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "El precio de mercado es negativo ${isToday ? "hoy" : "mañana"} de $van a $tot. Aun así, otro momento es más barato, porque en esas horas los costes de red son más altos.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "El precio de mercado es negativo ahora, hasta ${_las(tot)}. Aun así, otro momento es más barato, porque en esas horas los costes de red son más altos.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "En Alemania, el precio de mercado es negativo ${isToday ? "hoy" : "mañana"} $uren.";
  @override
  String get deMeestalNl => "En los Países Bajos suele pasar lo mismo.";
  @override
  String get deMeestalBe => "En Bélgica suele pasar lo mismo.";
  @override
  String get deAdviesDynamisch =>
      "Con tu tarifa dinámica, mejor no viertas a la red en esas horas. Si hace falta, apaga tu inversor en la app de tu inversor. Pon los aparatos grandes en esas horas.";
  @override
  String get deAdviesVast =>
      "Con un precio fijo o compensación no tienes que hacer nada. Usa tu propia electricidad solar.";
  @override
  String deGoedkoopst(String uren) =>
      "Según el precio alemán, las tres horas más baratas son $uren. Suelen ser también las más baratas para ti.";
  @override
  String get deBron =>
      "Según el precio de mercado alemán, no tu propio precio. Fuente: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Fuente: precio de mercado alemán, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "En Austria el precio de mercado también puede ser negativo entonces.";
  @override
  String get deKanOokCh =>
      "En Suiza el precio de mercado también puede ser negativo entonces.";
  @override
  String get deKanOokCz =>
      "En Chequia el precio de mercado también puede ser negativo entonces.";
  @override
  String get de51Nieuw =>
      "Las instalaciones más nuevas pueden no recibir pago por la electricidad vertida en esas horas. Usa o almacena entonces tu propia electricidad solar.";
  @override
  String get de51Mogelijk =>
      "¿Tu instalación se puso en marcha el 25 de febrero de 2025 o después? Entonces puede que no recibas pago por la electricidad vertida en esas horas. Usa o almacena entonces tu propia electricidad solar.";
  @override
  String get deNieuwVraag =>
      "Instalación puesta en marcha el 25 de febrero de 2025 o después";
  @override
  String get deNieuwUitleg =>
      "Entonces puede que no recibas pago por la electricidad vertida en las horas con precio de mercado negativo.";
  @override
  String de60Voorstel(String watt) =>
      "Propuesta: el 60\u00A0% de la potencia, $watt. Las instalaciones nuevas sin contador inteligente a menudo no pueden verter más. Cámbialo si en tu caso es distinto.";
  @override
  String get deVanaf2027Vraag =>
      "Instalación puesta en marcha el 1 de enero de 2027 o después";
  @override
  String get deVanaf2027Uitleg =>
      "Entonces a menudo solo puedes verter el 50\u00A0% de la potencia, en lugar del 60\u00A0%.";
  @override
  String de50Voorstel(String watt) =>
      "Propuesta: el 50\u00A0% de la potencia, $watt. Las instalaciones puestas en marcha desde 2027 a menudo no pueden verter más hasta que haya un contador inteligente con caja de control. Cámbialo si en tu caso es distinto.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Propuesta: el 50\u00A0% de la potencia, $watt. Las instalaciones de 20\u00A0kWp o más puestas en marcha desde 2027 a menudo no pueden verter más, ni siquiera con contador inteligente. Cámbialo si en tu caso es distinto.";
  @override
  String get netUrenTitel =>
      "Horas de red baratas (§ 14a, módulo 3)";
  @override
  String get netUrenUitleg =>
      "¿Tienes con tu distribuidora una tarifa de red variable según la hora para tu bomba de calor, cargador o batería? Elige tu distribuidora. Si no está en la lista, introduce las horas baratas de su hoja de precios.";
  @override
  String get netUrenOpRekening =>
      'En tu factura de la luz, busca «Netzbetreiber». Puede ser una empresa distinta de tu comercializadora.';
  @override
  String get netUrenZoek =>
      'Buscar por nombre o lugar';
  @override
  String get netUrenOmgeving =>
      'En tu zona';
  @override
  String get netUrenAlle =>
      'Todas las distribuidoras';
  @override
  String netUrenVanafDag(String datum) =>
      "Desde el $datum, tu tarifa de red depende de la hora. Entonces la app planifica en las horas más baratas.";
  @override
  String get netUrenZelf =>
      'La app no tiene las horas de esta empresa. Introdúcelas a partir de su hoja de precios.';
  @override
  String get netUrenToevoegen =>
      "Añadir horas";
  @override
  String get netUrenGeen =>
      "Sin rellenar";
  @override
  String get deAdviesEigenApp =>
      "Mira tu propia app de precios; si allí el precio es negativo, mejor no viertas a la red.";
  @override
  String get gbMeterOpGmt => 'Mi contador se queda en GMT todo el año';
  @override
  String get gbWintertijdUren =>
      "Algunos contadores se quedan en horario de invierno (GMT) todo el año. Entonces, en verano, tus horas baratas empiezan una hora más tarde en el reloj. Míralo en tu factura o pregunta a tu comercializadora.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Tu batería carga más despacio de lo que da tu sol. Desde ${_las(tijd)} más o menos, parte de tu sol ya va a la red: un buen momento para tus aparatos.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Agua caliente: muy poco sol estas semanas. Deja que tu bomba de calor siga su propio programa.";
  @override
  String get warmtepompBoilerVoet =>
      "¿Tu bomba de calor tiene un programa que a veces calienta el agua más de lo normal (contra la legionela, una bacteria)? Déjalo activado.";
  @override
  String get boilerBalkonDal =>
      "Termo: tu kit solar de balcón es demasiado pequeño para el termo. Deja que caliente en tus horas baratas.";
  @override
  String get boilerBalkonEenPrijs =>
      "Termo: tu kit solar de balcón es demasiado pequeño para el termo. La hora no cambia tu factura.";
  @override
  String get boilerBalkonNacht =>
      "Termo: tu kit solar de balcón es demasiado pequeño para el termo. Deja que caliente de noche.";
  @override
  String get uurEenheid => 'h';
  @override
  String get ogMeldingSchatting =>
      "Es una estimación: la app no sabe cuánta carga tiene tu batería. Mira cuánta carga tiene e indícalo en la app ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Sobra hoy: ${approxKwh(kwh)} para aparatos grandes.'
      : 'Sobra mañana: ${approxKwh(kwh)} para aparatos grandes.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Si no puede esperar: vigila la batería.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Mañana la hora da igual';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Mañana tu batería apenas recibe sol.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "¿Tu contrato dice «dinámico» o la app de tu comercializadora muestra un precio por hora o por cuarto de hora? Entonces elige «$contractUur».";
  @override
  String get contractUurWel =>
      "La app consulta cada día los precios por hora de tu zona y te dice cuándo funcionan más barato tus aparatos.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "El reloj de tu teléfono no está bien. Pon la hora en automático en los ajustes del teléfono y las horas de la app serán correctas.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'La notificación de la noche no llegó ${_plural(n, one: 'una vez', other: '$n veces')} en los últimos días. A menudo el teléfono detiene la app para ahorrar batería.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Funciona cuando las notificaciones están activadas ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (¿reloj de la máquina aún sin cambiar? Entonces $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Explicación: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Este número es de tu lugar anterior y aquí no cuenta. Cuando sepas lo que tus placas han producido aquí en un año, escríbelo.";
  @override
  String get wegVervangVraag =>
      "Ya tienes este viaje planeado. ¿Quieres sustituirlo por el nuevo?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "No se ha podido preparar tu plan ahora mismo. No es cosa de tu conexión a internet. Vuelve a intentarlo.";
  @override
  String get autoNietMorgen =>
      "Coche: mañana no habrá sol suficiente para cargar. Carga cuando te venga bien.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Tu batería: mañana por la noche ${approxKwh(kwh)}${ochtend ? ', suficiente hasta la mañana' : tot == null ? '' : ', suficiente hasta ${_las(tot)} aprox.'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: mañana por la noche con tu batería, desde ${_las(tijd)}";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Mañana se aplica todo el día tu tarifa más baja. La hora da igual.';
  @override
  String get frSeizoenUren =>
      'En Francia, tus horas baratas pueden cambiar entre verano e invierno. Revísalas en tu factura cuando cambie la temporada (1 de abril y 1 de noviembre).';
  @override
  String get landVraagPerioden =>
      '¿Tu factura muestra un precio por kWh distinto en P1, P2 y P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'hoy $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Tarifa de día y noche";
  @override
  String get tariefTijdvakken => "Tarifa por periodos horarios";
  @override
  String get tariefNachtLaag => "Tarifa nocturna muy baja";
  @override
  String get tariefMiddag => "Horas baratas al mediodía";
  @override
  String get tariefNetUren => "Peaje de red según la hora";
  @override
  String get salderenNaam => "balance neto";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Canjear un código';
  @override
  String get huisTeGroot =>
      'Hay demasiado para compartir. Las personas de tu hogar no ven por ahora los nuevos ciclos de este teléfono. Inténtalo de nuevo más tarde.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "A ${_las(tijd)} indicaste el nivel: unos $kwh\u00A0kWh. Desde entonces la app calcula con ese dato.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "A ${_las(tijd)} tu batería conectada marcaba unos $kwh\u00A0kWh. Desde entonces la app calcula con ese dato.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "El mejor momento para tus aparatos: con tu propio sol o en las horas baratas."
          : zon
              ? "El mejor momento para tus aparatos: con tu propio sol."
              : "El mejor momento para tus aparatos: en las horas baratas.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag un lavado puede recibir ${approxKwh(kwhDag)} de sol propio, ${isToday ? 'hoy' : 'mañana'} ${approxKwh(kwhNu)}. ${isToday ? 'Hoy' : 'Mañana'} no hay un buen momento soleado para tus aparatos; ese día, probablemente sí.";
  @override
  String get regelNaVensterZon =>
      "Ya no cabe en la parte más soleada del día. Después, el sol aún cubre gran parte del ciclo; cuánto, se indica arriba.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "¿Cuándo encender?";
  @override
  String get inAgendaBestand =>
      "Compartir como archivo de calendario";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Esta comparación sale algo a favor de tu propio contrato: la app colocó estos lavados justo en sus horas baratas.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Las horas son las de casa.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Las condiciones o la política de privacidad han cambiado. Están en $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Compartir horas baratas (p. ej., para imprimir)";
  @override
  String get koelkastTitel =>
      "Horas baratas para los próximos 7 días";
  @override
  String get koelkastVoet =>
      "Las horas fijas de tu contrato de luz. Vía SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Faltan los precios por hora de hoy. Revisa tu conexión a internet y vuelve a intentarlo.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Elige primero tu país.";
  @override
  String get adStekkerTelt =>
      "Las placas enchufables también cuentan.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Para el tiempo de tu zona. Sin dirección, sin GPS: basta una localidad cercana.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      '¿Pones en marcha un aparato? Toca «$timer» o «$aan». Así cuenta aquí.';
  @override
  String get dagenWeerLanger =>
      'Los días ya vuelven a alargarse.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Este número es de tus placas anteriores y ahora no cuenta. Cuando sepas lo que tus placas actuales producen en un año, escríbelo.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Los ciclos anteriores también cuentan con tus precios de hoy. Si tus precios cambian, este importe cambia con ellos.";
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
      'Deja los electrodomésticos para ${isTomorrow ? 'mañana' : 'el ${weekdagLang(weekday)}'}: '
      'habrá más sol, en la franja $venster '
      '(${onzeker ? 'aún no es seguro' : 'estimación'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Probablemente no hará mucho más sol '
      '${isToday ? 'en los próximos días' : 'en los días siguientes'}. Si la '
      'tarea no puede esperar, ${isToday ? 'hoy' : 'mañana'} en la franja '
      '$venster es tu mejor opción (en parte con tu propio sol).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Espera al ${weekdagLang(weekday)}${onzeker ? ' (aún no es seguro)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Mejor día para tus aparatos: el ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'No se ha podido guardar. ¿Está lleno tu teléfono? Libera algo de espacio y vuelve a intentarlo.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'de $van a $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Gracias. La previsión se queda como está.";
  @override
  String get terugbetaaldBewaard => "Tus ajustes y tu registro se conservan.";
  @override
  String allesWissenBewaar(String knop) =>
      "No se puede deshacer. ¿Quieres guardar tus datos? Toca primero «$knop».";
  @override
  String allesWissenHuizen(String namen) =>
      "También se borran tus otras viviendas: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Este teléfono también sale de tu hogar. Los demás conservan sus propios datos.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "¿Quieres seguir recibiendo notificaciones? Toca este aviso o abre la app. Si no, las notificaciones se detienen solas.";
  @override
  String get laatsteVoorStilLente =>
      "Después recibirás como mucho una más, cuando vuelva el sol en primavera.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Tus baterías están al ${percent(a)} y al ${percent(b)}.";
  @override
  String get kanaalLopend =>
      "Ciclos en marcha";
  @override
  String get kanaalLopendUitleg =>
      "Cuándo termina un aparato, mientras funciona";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam: termina hacia ${_las(tijd)}";
  @override
  String get snelWanneerKort =>
      "¿Cuándo?";
  @override
  String get snelWanneerLang =>
      "Lavadora: ¿cuándo?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Ajustes → Batería → Inicio de aplicaciones → SunMoment → desactiva «Gestionar automáticamente» y activa todos los interruptores.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Ajustes → Aplicaciones → SunMoment → Uso de batería de la aplicación → elige «Sin restricciones».',
  ];
  @override
  List<String> get hulpRealme => const [
    'Ajustes → Batería → Ajustes de ahorro de energía → Gestión de batería de aplicaciones → SunMoment → activa «Permitir actividad en segundo plano».',
  ];
  @override
  List<String> get hulpVivo => const [
    'Mantén pulsado el icono de SunMoment → Información de la aplicación → Batería → Optimización de batería → elige «No optimizada».',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Lo que sí puedes hacer";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Compara tu precio con una oferta con horas baratas, con tus propias cifras.";
  @override
  String get eenPrijsTipsUitleg =>
      "Cómo gastar menos electricidad, con la fuente.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Solo una prueba: tus ajustes no cambian.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "La app no puede leer este archivo. Elige un archivo creado por SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Domingo: mejor día para la colada de la semana";
  @override
  String get weekKeuzeUitleg =>
      "Un aviso el domingo por la tarde, solo si un día es claramente más soleado.";
  @override
  String get kanaalOverzicht =>
      "Resúmenes";
  @override
  String get kanaalOverzichtUitleg =>
      "El domingo por la tarde, el mejor día para la colada de la semana; y el día 1, tu mes con tu sol";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Ayer: previsto $verwacht, real $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Ayer la app preveía $verwacht. No sabe cuánto produjeron de verdad tus placas.";
  @override
  String get recordSindsBegin =>
      "Probablemente el día más soleado desde que usas la app.";
  @override
  String recordSinds(String datum) =>
      "Probablemente el día más soleado desde el ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Aviso cuando el precio es bajo";
  @override
  String get prijsMeldingUitleg =>
      "Como mucho uno al día, solo de día.";
  @override
  String get prijsMeldingNegatief =>
      "Precio de mercado por debajo de 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Tu precio por debajo de $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Introduce tu propio precio por kWh y podrás elegir también tu propio límite.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Precio de mercado por debajo de 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Lo que pagas entonces depende de tu contrato.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Precio bajo: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Tu precio estará entonces por debajo de $grens por kWh, con tus propios impuestos y margen.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Tu teléfono no ha podido guardar la clave de tu contador ahora mismo. Inténtalo de nuevo en un momento.";
  @override
  String get nietBewaard =>
      "Tu teléfono no ha podido guardarlo ahora. Inténtalo de nuevo en un momento.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Hoy tu batería apenas recibe sol.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Hecho: tus placas dan ahora $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Control: ¿siguen siendo correctas las reglas de la app? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Comprobación: ¿qué marcas para conectar están desactivadas de momento? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Normas donde vives";
  @override
  String get regelsUitleg =>
      "Estas son las normas que se aplican a tu lugar. En cada una ves la fuente y cuándo la comprobamos.";
  @override
  String get regelsGeen =>
      "La app no tiene normas propias para tu lugar. Calcula con lo que tú indicas.";
  @override
  String get regelsVerouderd =>
      "Algunas normas para tu lugar llevan mucho tiempo sin revisarse. Volverán tras una actualización de la app.";
  @override
  String get regelBesparing =>
      "Lo que ahorra un kWh de tu propio sol";
  @override
  String get regelRegeling =>
      "Régimen de vertido a la red";
  @override
  String get regelOudeRegeling =>
      "Régimen antiguo de vertido a la red";
  @override
  String get regelPiek =>
      "Peaje de red sobre tu consumo más alto";
  @override
  String get regelSpitsuren =>
      "Horas de mucha demanda en la red";
  @override
  String get regelStekker =>
      "Placas solares enchufables";
  @override
  String get regelFeestdagen =>
      "Festivos con horas baratas";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "La lista de este año aún no se ha publicado. Hasta entonces, la app cuenta un festivo como un día laborable normal.";
  @override
  String regelTarief(String naam) =>
      "Tarifa $naam";
  @override
  String regelNagekeken(String datum) =>
      "Comprobado el $datum";
  @override
  String get regelStatusGeldt =>
      'Se aplica ahora';
  @override
  String get regelStatusBesloten =>
      'Decidido, aún no se aplica';
  @override
  String regelVanaf(String datum) =>
      "Vale desde el $datum";
  @override
  String get regelKloptNiet =>
      "¿No es correcto?";
  @override
  String regelFeedback(String id) =>
      "La norma $id no es correcta.\n¿Qué es distinto?\n¿Conoces la fuente oficial? Pon el enlace aquí:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Medido por tu contador, en las horas propuestas: $kwh de tu propio sol.";
  @override
  String get gemetenAlleenOpen =>
      "Solo medido mientras «Hoy» estaba abierto. La estimación de arriba cuenta todas las horas.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Una semana con poco sol. Cuando llegue un día soleado, lo verás aquí.";
  @override
  String stekkerMinderDan(int watts) =>
      "Aquí tu kit debe entregar menos de $watts vatios en total.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Tu teléfono no ha podido leer la clave de tu contador ahora mismo. Inténtalo de nuevo en un momento: la conexión se mantiene.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Aquí las placas no se pueden conectar a un enchufe. Solo un electricista autorizado puede conectarlas de forma fija.";
  @override
  String get stekkerRegelsOnbekend =>
      "No conocemos las normas para kits solares de balcón en tu país. Cuántos vatios se permiten y si puedes enchufarlo por tu cuenta cambia según el país. Consulta las normas locales antes de conectarlo.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "¿Tu Shelly tiene contraseña? Entonces la app no puede leerlo por ahora. Deja la contraseña activada.";
  @override
  String get koppelStapHuawei =>
      "Pide a tu instalador que active Modbus TCP en tu dongle o inversor Huawei. La app solo lee.";
  @override
  String get koppelStapSungrow =>
      "Pide a tu instalador que active Modbus TCP en tu Sungrow WiNet-S, o usa el puerto LAN del inversor. Escribe aquí la dirección IP.";
  @override
  String get koppelStapOpenDtu =>
      "Deja activada la lectura sin contraseña en los ajustes de seguridad de OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "Activa el modo local en la app AP EasyPower. La app lee por el puerto 8050.";
  @override
  String get koppelStapMarstek =>
      "Activa la Open API en la app de Marstek. Si no funciona, pregunta al soporte de Marstek. Escribe aquí la dirección IP de tu batería.";
  @override
  String get koppelStapHomey =>
      "Activa la API local en los ajustes de tu Energy Dongle en la app Homey. Allí también aparece la dirección IP. La app solo lee un contador sin cifrado, como en los Países Bajos y Bélgica.";
  @override
  String get koppelStapSparky =>
      "La API local está activa desde el firmware 95 (Flint: 105). Puedes comprobarlo en la app Chargee: Profile → My House → Local API. La app solo lee un contador sin cifrado, como en los Países Bajos y Bélgica.";
  @override
  String get koppelStapSmartGateways =>
      "Conecta el gateway a tu wifi como indica el manual de Smart Gateways. Escribe aquí la dirección IP del gateway; la encuentras en tu router. La app lee el puerto 82.";
  @override
  String get koppelStapEcoTracker =>
      "Escribe aquí la dirección IP de tu EcoTracker; la encuentras en tu router. ¿No hay conexión? Comprueba en la app everHome que Lokaler HTTP-Server está activado.";
  @override
  String get aqKoppelStapAdres =>
      "Escribe aquí la dirección IP de este aparato; la encuentras en tu router. La app solo lee.";
  @override
  String get aqKoppelStapGoEController =>
      "En la app de go-e, activa la API HTTP v2 local de tu Controller. Escribe aquí la dirección IP del Controller. La app solo lee la red y las placas.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Escribe la dirección IP de tu SmartEVSE. La app lee el medidor que en el menú se llama EV METER; si está en Disabled, no hay potencia que leer.";
  @override
  String aqKoppelMenu(String pad) =>
      "En el menú del fabricante: $pad. En otro idioma puede llamarse de otra forma.";
  @override
  String get koppelStapEvcc =>
      "Escribe aquí la dirección IP del dispositivo donde funciona evcc; la encontrarás en tu router. La app lee de evcc tu batería doméstica, tus placas y lo que está cargando ahora tu cargador, puerto 7070. No controla nada. Si evcc tiene un medidor de red, la app también lee lo que mide.";
  @override
  String get koppelStapIammeter =>
      "Conecta tu IAMMETER a tu wifi. Escribe aquí su dirección IP; la encontrarás en tu router. La app solo lee la potencia, sin la nube de IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "En IoTaWatt, llama Grid a la serie de tu conexión a la red y Solar a la de tus placas. Activa «Allow negative values» en Grid para que la app vea cuándo viertes a la red. ¿Tu IoTaWatt tiene contraseña? Entonces la app no puede leerlo por ahora. Mantén la contraseña.";
  @override
  String get koppelStapEchonet =>
      "Escribe aquí la dirección IP de tu controlador HEMS, tu batería doméstica o tu inversor; la encontrarás en tu router. La app pregunta por ECHONET Lite qué hacen ahora tus placas, tu batería doméstica y tu contador. No controla nada.";
  @override
  String get koppelStapAmsReader =>
      "Dale a tu AMS reader una dirección fija en tu router y escribe aquí esa dirección IP. La app lee la potencia directamente del lector, sin nube. Una contraseña en el lector puede seguir activada.";
  @override
  String get koppelShellyKanalen =>
      "Sumar todos los canales";
  @override
  String get koppelShellyKanalenHulp =>
      "Tu Shelly tiene más de un canal. ¿Miden juntos toda la casa? Activa esto. ¿Algún canal mide solo las placas o un aparato? Déjalo desactivado.";
  @override
  String get koppelTekenOm =>
      "Cambiar el signo (+ y −)";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "La compra queda vinculada a tu cuenta de Apple. Si alguien de tu hogar usa su propia cuenta, tendrá que comprar la app por separado.";
  @override
  String get koopAccountGoogle =>
      "La compra queda vinculada a tu cuenta de Google. Si alguien de tu hogar usa su propia cuenta, tendrá que comprar la app por separado.";
  @override
  String get geldTerugIos =>
      "¿No te convence? Puedes pedir a Apple un reembolso: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Prueba aún no iniciada · abre SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Conecta tu contador o inversor (prueba)';
  @override
  String get koppelProefUitleg =>
      'Nuevo: la app solo lee, en tu propio wifi. Un informe de prueba nos ayuda.';
  @override
  String get koppelStuurVerslag =>
      'Enviar informe de prueba';
  @override
  String get koppelVerslagVraag =>
      'Funciona. ¿Quieres ayudarnos? Envía el breve informe de prueba. No incluye ninguna dirección ni número de serie.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (estimado)';
  @override
  String get heleDagUren => 'todo el día';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Tu luz es más barata en horas fijas. Sin la app, un aparato suele funcionar en esas horas baratas. Por eso aquí no hay importe. Introduce en $instellingen → $stroomEnPrijs los precios por kWh de tus horas; así la app calcula el importe.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Placas bajo la nieve";
  @override
  String get sneeuwUitleg =>
      "Hoy la app no cuenta con el sol. La app deja fuera este día cuando aprende cuánto producen tus placas.";
  @override
  String get sneeuwGezet =>
      "Placas bajo la nieve: hoy la app no cuenta con el sol.";
  @override
  String get buurDelen => "Cuéntaselo a un vecino con placas";
  @override
  String get buurTekst =>
      "SunMoment te dice cuándo poner la lavadora y el lavavajillas con tu propia energía solar.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Ahora sobran $kw\u00A0kW.";
  @override
  String vorigeWeekOpZon(int n) =>
      "La semana pasada: ${_plural(n, one: 'una vez', other: '$n veces')} con tu propio sol.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Contador";
  @override
  String get koppelGroepOmvormer =>
      "Inversor";
  @override
  String get koppelGroepBatterij =>
      "Batería";
  @override
  String get koppelBatterijViaOmvormer =>
      "¿Tu batería está conectada al inversor (por ejemplo BYD)? En ese caso, conecta el inversor: también muestra la batería.";
  @override
  String get koppelIpNakijken =>
      "Comprueba también que la dirección IP es correcta. La encuentras en tu router o en la app del aparato.";
  @override
  String get tKoppelAnderAntwoordt =>
      "No responde, aunque tu otro aparato sí responde. ¿Está encendido, o tu router le dio otra dirección IP?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Atención: según su propio reloj, esta medición es de ${_las(tijd)}. ¿Sigue recibiendo datos el aparato y está bien su reloj?";
  @override
  String get koppelPoortDicht =>
      "El aparato está ahí, pero no deja entrar a la app. Probablemente la conexión sigue desactivada.";
  @override
  String get koppelNacht =>
      "Ahora es de noche. Algunos inversores duermen y no responden. Vuelve a probar durante el día.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Para un contador P1 con la nueva API (v2). Toca Probar. Luego pulsa el botón de tu contador P1 cuando la app lo pida.";
  @override
  String get koppelDrukKnop =>
      "Pulsa ahora brevemente el botón de tu contador P1. La app está esperando.";
  @override
  String get koppelKnopTeLaat =>
      "No se pulsó el botón. Toca Probar otra vez.";
  @override
  String get koppelCertFout =>
      "Este aparato no puede demostrar que es un contador HomeWizard auténtico. La app no habla con él.";
  @override
  String get koppelSleutelWeg =>
      "La app ya no puede leer tu contador. Toca Probar y pulsa otra vez el botón.";
  @override
  String get koppelStapKostal =>
      "Pide a tu instalador que active Modbus/SunSpec (TCP) en tu inversor KOSTAL. Escribe aquí la dirección IP.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Más sobre la compra";
  @override
  String get liveMinderZon =>
      "Ahora tus placas producen menos de lo previsto.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Tu inversor indica una avería. Mira en su propia app o llama a tu instalador.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "¿Qué haría una batería en casa?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Con una batería de $size\u00A0kWh: unos ${oneOrRange(low, high)}\u00A0kWh al día de la batería para tu hogar, en los próximos $n días.";
  @override
  String get batterijCheckGeen =>
      "En los próximos días sobra demasiado poco sol para cargar una batería.";
  @override
  String get batterijCheckUitleg =>
      "Una estimación con la previsión del tiempo y el consumo con el que cuenta la app (90\u00a0% útil, 89\u00a0% de rendimiento). No es un consejo de compra ni dice nada sobre la amortización.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "A partir de kilómetros";
  @override
  String get autoKmVeld =>
      "Kilómetros entre dos cargas";
  @override
  String get autoVerbruikVeld =>
      "Consumo de tu coche (kWh por 100\u00A0km, aparece en la pantalla del coche)";
  @override
  String get autoTweeAutos =>
      "¿Dos coches en un solo cargador? Suma lo que cargan entre los dos.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Así es un día (ejemplo)";
  @override
  String get voorbeeldLabel =>
      "Ejemplo, no tu casa";
  @override
  String voorbeeldDag(String from, String to) =>
      "Un día soleado. El mejor momento para tus aparatos es entre ${_las(from)} y ${_las(to)}.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: haz que arranque a ${_las(at)}";
  @override
  String get voorbeeldUitleg =>
      "Así es la pantalla Hoy. Una vez configurada, la app calcula con tu lugar, tus placas y tus aparatos. Los importes solo aparecen con tus propios datos.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Enchufe inteligente (Shelly)";
  @override
  String get stekkerUitleg =>
      "Enciende un aparato con un enchufe Shelly en tu propio wifi. Solo cuando pulsas el botón, nunca solo. No para la secadora. Deja funcionar un aparato solo cuando sea seguro. Solo funciona con un aparato que, tras un corte de luz, continúa solo con el programa ya elegido. Pruébalo antes.";
  @override
  String stekkerAdres(String name) =>
      "Dirección del enchufe para $name";
  @override
  String get stekkerKnop =>
      "Encender con enchufe";
  @override
  String get stekkerFout =>
      "El enchufe no respondió. Enciende tú el aparato.";
  @override
  String get stekkerWachtwoord =>
      "Contraseña del enchufe (solo si pusiste una)";
  @override
  String get stekkerFoutWachtwoord =>
      "El enchufe pide una contraseña, o la contraseña no es correcta. Enciende tú el aparato.";
  @override
  String get stekkerFoutGeweigerd =>
      "El enchufe se niega a encenderse: se ha protegido (demasiada potencia, demasiado calor o un fallo de tensión). El aparato no está encendido.";
  @override
  String stekkerTimer(int minutes) =>
      "El enchufe está encendido, pero un temporizador del enchufe lo apagará solo en $minutes min. Si tu programa dura más, desactiva ese temporizador en la app de Shelly.";
  @override
  String get stekkerFoutHttps =>
      "Este enchufe solo habla de forma segura (HTTPS, como los Shelly nuevos). La app aún no puede hacerlo en iPhone y iPad. Enciende tú el aparato.";
  @override
  String get stekkerFoutAnder =>
      "En esta dirección responde un dispositivo distinto al de antes. No se ha encendido nada. Si es tu enchufe nuevo, vuelve a introducir la dirección.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Otro inversor SunSpec";
  @override
  String get koppelStapSma =>
      "Pide a tu instalador que active Modbus en tu inversor SMA. Después la app lee sin contraseña. Escribe aquí la dirección IP.";
  @override
  String get koppelStapSolarEdge =>
      "Pide a tu instalador que active Modbus TCP en tu inversor SolarEdge; solo funciona con un cable de red. Solo puede conectarse un dispositivo a la vez. La app prueba sola los puertos 1502 y 502.";
  @override
  String get koppelStapSunSpec =>
      "Pide a tu instalador que active Modbus TCP (SunSpec). Dile que la app solo lee.";
  @override
  String get koppelStapVictron =>
      "En la pantalla de tu Victron GX: Settings → Integrations → Modbus TCP Server → activado. Elige solo lectura si puedes elegirlo.";
  @override
  String get koppelStapZendure =>
      "En la app de Zendure, añade HEMS y vuelve a cerrarlo. Así se activa la API local.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Hecho: tu batería está ahora al ${percent(pct)}.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Tu batería estará llena hacia ${_las(tijd)}; enciende tus aparatos después.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Conecta tu contador o inversor";
  @override
  String get koppelIntro =>
      "¿Tienes un contador inteligente o un inversor en tu wifi? Entonces la app muestra lo que de verdad generas ahora. Solo lectura, solo en casa.";
  @override
  String get koppelZoeken =>
      "Buscando contadores que se anuncian en tu wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "Buscar de nuevo";
  @override
  String get koppelNietsGevonden =>
      "Ningún contador se anuncia en tu wifi. La mayoría de las marcas no lo hacen: elige tu marca abajo.";
  @override
  String get koppelKiesMerk =>
      "O elige tu marca";
  @override
  String get koppelIpAdres =>
      "Dirección IP";
  @override
  String get koppelIpHulp =>
      "Está en la app de tu router o en la pantallita del aparato. Se parece a 192.168.1.23.";
  @override
  String get koppelTest =>
      "Probar";
  @override
  String get koppelBewaar =>
      "Guardar";
  @override
  String get koppelOntkoppel =>
      "Desconectar";
  @override
  String koppelLaatstGezien(String tijd) =>
      "visto por última vez a ${_las(tijd)}";
  @override
  String get koppelNogNietGezien =>
      "aún no visto";
  @override
  String koppelGeluktTerug(String kw) =>
      "Hecho: tu contador dice que ahora viertes $kw\u00A0kW a la red.";
  @override
  String get koppelStapHomeAssistant =>
      "En Home Assistant, crea un token de acceso de larga duración en tu perfil → Seguridad y pégalo abajo. Escribe la dirección IP de tu Home Assistant (puerto 8123). La app lee la red, las placas y la batería tal como las conoce tu panel de Energía. Mejor crea para ello un usuario aparte sin permisos de administrador.";
  @override
  String get koppelStapYouless =>
      "Escribe la dirección IP de tu YouLess; la encontrarás en tu router. La app lee la potencia del propio YouLess, sin nube. ¿Tiene contraseña? Entonces la app no puede leerlo, porque no inicia sesión. Deja la contraseña activada.";
  @override
  String get koppelStapEsphome =>
      "Escribe la dirección IP de tu SlimmeLezer u otro lector P1 con ESPHome. El servidor web de ESPHome debe estar activado; en el SlimmeLezer lo está de serie. La app solo lee la potencia.";
  @override
  String get koppelStapPowerfox =>
      "Escribe la dirección IP de tu poweropti y, abajo, el ID del dispositivo que aparece en la etiqueta. La conexión local solo funciona con el servicio de pago powerfox PRO y el firmware v2.02.07 o posterior.";
  @override
  String get koppelStapWattwaechter =>
      "Escribe la dirección IP de tu WattWächter. ¿Has activado la seguridad de la API? Entonces pega abajo el token de lectura de Einstellungen → API-Sicherheit. Si no da potencia, desbloquea primero el PIN de tu contador.";
  @override
  String get koppelStapSmaMeter =>
      "Escribe la dirección IP de tu SMA Energy Meter o Sunny Home Manager. El contador envía sus mediciones a tu red por sí solo; tu router debe dejar pasar el multicast.";
  @override
  String get koppelStapFritz =>
      "Escribe la dirección IP de tu FRITZ!Box (normalmente 192.168.178.1) y un usuario de la FRITZ!Box con el permiso Smart Home; mejor crea uno aparte para ello. La app solo lee lo que mide tu FRITZ!Smart Energy 250.";
  @override
  String get koppelStapTasmota =>
      "Escribe la dirección IP de tu dispositivo Tasmota. Para un enchufe, deja Valor vacío. Para un lector IR en tu contador, escribe el nombre de tu script, por ejemplo SML.Power_curr. Si tiene contraseña web, escríbela.";
  @override
  String get koppelStapGoodwe =>
      "Activa Modbus TCP en la app SEMS+; para ello tu inversor debe estar conectado a internet. Si no funciona, pídeselo a tu instalador. Escribe aquí la dirección IP de tu inversor. La app solo lee.";
  @override
  String get koppelStapAnker =>
      "En la app de Anker, activa Modbus TCP en los ajustes para terceros (Three-Party Control). Escribe aquí la dirección IP de tu Solarbank o Smart Meter. Funciona con Solarbank Max, XE y 4 E5000 Pro, no con Solarbank 1, 2 o 3.";
  @override
  String get koppelStapPeblar =>
      "En la página web de tu Peblar, crea un token para la API local en los ajustes avanzados y pégalo abajo. Escribe aquí la dirección IP del cargador. Firmware 1.6 o posterior.";
  @override
  String get koppelStapGoE =>
      "En la app de go-e, activa la API HTTP local v2. Escribe aquí la dirección IP de tu cargador. La app solo lee si el coche está cargando y a qué velocidad.";
  @override
  String get koppelStapNrgkick =>
      "En la app de NRGkick, activa la API local. Escribe aquí la dirección IP. Si has puesto un nombre de usuario y una contraseña para la API, escríbelos.";
  @override
  String get koppelStapKebaP30 =>
      "Pide a tu instalador que active la interfaz UDP con el interruptor DIP DSW1.3 dentro del cargador. Escribe aquí la dirección IP. No uses Modbus a la vez.";
  @override
  String get koppelStapKebaP40 =>
      "En la app KEBA eMobility, activa Modbus TCP. Escribe aquí la dirección IP de tu cargador. No uses la interfaz UDP a la vez.";
  @override
  String get koppelStapCfos =>
      "Escribe la dirección IP de tu cFos Power Brain. Si la página web tiene contraseña, escribe el usuario y la contraseña.";
  @override
  String get koppelStapWarp =>
      "Escribe la dirección IP de tu cargador WARP. La app lee su contador integrado; un WARP sin contador no da potencia.";
  @override
  String get koppelStapSessy =>
      "Escribe la dirección IP de tu Sessy y el nombre de usuario y la contraseña impresos en el dongle. La app lee la carga y la potencia de la batería.";
  @override
  String get koppelStapSessyP1 =>
      "Escribe la dirección IP de tu dongle Sessy P1 y el nombre de usuario y la contraseña impresos en el dongle. La app lee lo que tomas de la red y lo que viertes a ella.";
  @override
  String get koppelStapFenecon =>
      "Escribe la dirección IP de tu FEMS. La interfaz de lectura viene con FEMS. ¿Has cambiado la contraseña de invitado? Entonces escribe la nueva abajo.";
  @override
  String get koppelStapIndevolt =>
      "En la app de Indevolt, activa la interfaz local (HTTP). Escribe aquí la dirección IP de tu batería.";
  @override
  String get koppelStapEcoflow =>
      "Activa Modbus TCP para tu EcoFlow STREAM, como lo describe EcoFlow. Escribe aquí la dirección IP de la unidad principal de tu sistema. La app solo lee.";
  @override
  String get koppelStapBluetti =>
      "Activa Modbus TCP en la página web de tu BLUETTI. Escribe aquí la dirección IP. La app solo lee.";
  @override
  String get koppelStapBluettiMeter =>
      "Activa Modbus TCP en la página web de tu BLUETTI S Meter. Escribe aquí la dirección IP. La app solo lee.";
  @override
  String get koppelStapHomevolt =>
      "Pide al soporte de Tibber que active la interfaz local de tu Homevolt. Después escribe aquí la dirección IP y la contraseña de la página web de tu Homevolt.";
  @override
  String get koppelWaaromInstallateur =>
      "¿Por qué a través de tu instalador?";
  @override
  String get koppelWaaromZo =>
      "¿Por qué hace falta?";
  @override
  String get koppelWaaromSma =>
      "En SMA, Modbus viene desactivado de fábrica. Solo se puede activar con un acceso de instalador, en el mismo menú que los ajustes de red, que SMA protege además con el código Grid Guard. Por eso lo hace tu instalador. Después, la app lee sin contraseña.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec está en los ajustes avanzados de tu KOSTAL. No están abiertos al propietario: entrar como instalador pide el código de servicio del instalador. Después, la app lee sin contraseña.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP viene desactivado de fábrica. Se activa en SolarEdge Go, la app para instaladores, en el menú de puesta en marcha del inversor. Por eso se lo pides a tu instalador.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Conviene saberlo: un inversor SolarEdge solo admite una conexión Modbus a la vez, y solo con cable de red. Si una batería doméstica, un gestor de energía, evcc u otra app ya la usa, solo uno de los dos puede conectarse: la app o ese sistema. La app dirá entonces que no llega al inversor. En ese caso, conecta mejor ese sistema (la app también lee evcc y Home Assistant) o un contador aparte, por ejemplo P1 o Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "El puerto 502 para Modbus TCP viene desactivado de fábrica en el WiNet-S, y Sungrow aconseja activar solo lo necesario. Sungrow no dice si el propietario puede hacerlo por su cuenta; tu instalador sí puede.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP se activa en la app SEMS+. GoodWe no dice si se puede con una cuenta normal de propietario. Si no lo consigues, tu instalador puede hacerlo. La app solo lee.";
  @override
  String get koppelWaaromKebaP30 =>
      "El interruptor DIP está dentro del cargador. Para llegar a él hay que abrir la carcasa, y detrás hay tensión de red. Es trabajo para un electricista: no abras el cargador por tu cuenta.";
  @override
  String get koppelWaaromHomevolt =>
      "La interfaz local del Homevolt viene desactivada de fábrica. Solo el soporte de Tibber puede activarla; antes comprueban si es posible con tu batería. Después eliges tú una contraseña para la página web de tu Homevolt.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox solo abre la interfaz local del poweropti con el servicio de pago PRO. Sin PRO, la app no puede leer tu poweropti, ni siquiera con el ID del dispositivo correcto.";
  @override
  String get koppelWaaromHomeAssistant =>
      "La app solo lee. Con un token de un usuario aparte sin permisos de administrador, la app no tiene más acceso del necesario. Si quieres dejarlo, borra ese token o ese usuario en Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Le dice a la app lo que viertes a la red o tomas de ella ahora mismo.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Le dice a la app lo que producen tus placas ahora mismo.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Le dice a la app cuánta carga tiene tu batería.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Le dice a la app si tu coche está cargando.";
  @override
  String get koppelZoekMerk =>
      "Busca tu marca";
  @override
  String get koppelZoekGeen =>
      "No se ha encontrado ninguna marca.";
  @override
  String get koppelZoekViaHub =>
      "¿No está tu marca? Si usas evcc o Home Assistant, conecta mejor eso: leen muchas otras marcas.";
  @override
  String get koppelGHomeWizardVraag =>
      "¿Tienes un medidor HomeWizard o un Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "La app no puede leer directamente los aparatos HomeWizard. ¿Ya lees tu HomeWizard en tu propio Home Assistant o evcc? Entonces conecta ese: la app lee allí tu medidor.";
  @override
  String get koppelGHomeWizardAndere =>
      "O conecta otro lector P1 que la app sí conoce:";
  @override
  String get koppelKlaarToken =>
      "Ten a mano: la dirección IP y un token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Ten a mano: la dirección IP y la contraseña.";
  @override
  String get koppelKlaarLogin =>
      "Ten a mano: la dirección IP, el nombre de usuario y la contraseña.";
  @override
  String get koppelKlaarApparaatId =>
      "Ten a mano: la dirección IP y el ID del dispositivo de la etiqueta.";
  @override
  String get koppelVraagModbusAan =>
      "Pregunta a tu instalador si Modbus TCP está activado.";
  @override
  String get koppelSolarEdgeBezet =>
      "¿Otro sistema ya usa la conexión Modbus? Tu SolarEdge solo admite una a la vez, y solo con cable de red.";
  @override
  String get koppelStapKostalKsem =>
      "En la página web de tu KOSTAL Smart Energy Meter, activa «TCP Slave» para Modbus y guarda los ajustes. Si no lo consigues, pídeselo a tu instalador. Escribe aquí la dirección IP de tu KSEM. La app solo lee. Deja desactivado el cifrado (TLS) de Modbus; la app lee por el puerto 502.";
  @override
  String get koppelStapNeurio =>
      "Escribe la dirección IP de tu sensor Neurio o Generac PWRview; la encontrarás en tu router. La app lee el sensor en tu propia red, sin cuenta.";
  @override
  String get koppelStapSolakon =>
      "Tu Solakon ONE debe estar en tu red, con Modbus TCP activado. Escribe aquí su dirección IP; la encontrarás en tu router. La app solo ve la red eléctrica si hay un contador de Solakon conectado. La app solo lee.";
  @override
  String get koppelStapSunEnergyXt =>
      "En la app SunEnergyXT, activa el modo local de tu batería. Escribe aquí la dirección IP de tu batería; la encontrarás en la app SunEnergyXT. La app solo escucha y no envía nada a la batería. Una prueba puede tardar hasta 11 segundos. Mientras el modo local está activado, la app SunEnergyXT no puede controlar la batería y los cambios de estrategia desde la nube están bloqueados. Desactiva de nuevo el modo local para deshacerlo.";
  @override
  String get koppelLoginFout =>
      "El dispositivo no acepta la contraseña o el token. Revísalo, escríbelo de nuevo y toca Probar.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Tu FRITZ!Box bloquea el inicio de sesión un rato después de una contraseña incorrecta. Espera unos minutos, revisa la contraseña y toca Probar.";
  @override
  String get koppelFritzStrooilicht =>
      "El FRITZ!Smart Energy 250 ve luz parásita. Comprueba que está recto y bien sujeto en el puerto óptico del contador.";
  @override
  String get koppelFritzGeenWaarden =>
      "El FRITZ!Smart Energy 250 no recibe ahora valores de tu contador. ¿Está en el puerto óptico del contador? Vuelve a intentarlo dentro de un minuto.";
  @override
  String get koppelSolakonMeter =>
      "Contador Solakon o pinza amperimétrica conectados";
  @override
  String get koppelStekkerVraag =>
      "¿Qué hay detrás de este enchufe? La app usa un enchufe solo para placas de balcón, nunca como tu conexión a la red.";
  @override
  String get koppelStekkerBalkon =>
      "Placas de balcón";
  @override
  String get koppelStekkerAnders =>
      "Otra cosa";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Conviene saberlo: mientras el modo local esté activado, ya no puedes controlar la batería con la app SunEnergyXT. Si vuelves a desactivar el modo local, podrás de nuevo, pero entonces esta app ya no puede leer la batería.";
  @override
  String get koppelStapMennekes =>
      "Pide a tu instalador que active en tu cargador el servidor Modbus TCP para sistemas de gestión de energía. Escribe aquí la dirección IP de tu cargador. Funciona con AMTRON 4You 500 y 4Business 700. La app solo lee.";
  @override
  String get koppelWaaromMennekes =>
      "Según la guía rápida de MENNEKES, solo un electricista cualificado puede activar el servidor Modbus TCP del cargador. Por eso se lo pides a tu instalador.";
  @override
  String get koppelStapSolarAssistant =>
      "La API local de SolarAssistant necesita una contraseña local: ponla en «Configuration → Configure local access». Escribe aquí la dirección IP de tu SolarAssistant y pega abajo un token de tu SolarAssistant. La app solo lee.";
  @override
  String get koppelStapSunStrong =>
      "Escribe aquí la dirección IP de tu PVS5 o PVS6; la encontrarás en tu router. Escribe abajo el número de serie de tu PVS; está en la app SunStrong Connect o en la etiqueta. Hace falta el firmware 2025.06 o posterior en un PVS6, 2025.11 o posterior en un PVS5. La app solo lee.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong saca la contraseña de la API local de tu PVS de su número de serie. La app la calcula ella misma a partir del número de serie y nunca la muestra. Solo esa contraseña se queda en este teléfono, en su almacenamiento seguro; el número de serie, no.";
  @override
  String get koppelStapBosch =>
      "Funciona con el K 40 RF (MX400) de Bosch, Buderus e IVT, firmware 15.00.01 o posterior. Escribe aquí la dirección IP de la pasarela; la encontrarás en tu router. Escribe abajo Login y Pass de la etiqueta de la pasarela. Pulsa a la vez durante 1 segundo los botones WLAN y Wireless de la pasarela (las luces parpadean en azul) y toca Probar antes de 5 minutos. La app solo lee.";
  @override
  String get koppelWaaromBosch =>
      "Bosch pide una sola vez Login y Pass de la etiqueta y una pulsación de los botones: así demuestras que tienes acceso a la pasarela. La app usa la contraseña de la etiqueta una sola vez para obtener un token y no la guarda. Solo el token se queda en este teléfono, en su almacenamiento seguro.";
  @override
  String get koppelKlaarSerienummer =>
      "Ten a mano: la dirección IP y el número de serie de tu PVS.";
  @override
  String get koppelKlaarLabel =>
      "Ten a mano: la dirección IP y Login y Pass de la etiqueta de la pasarela. También pulsarás dos botones de la pasarela.";
  @override
  String get koppelSerienummer =>
      "Número de serie";
  @override
  String get koppelLabelLogin =>
      "Login (etiqueta)";
  @override
  String get koppelLabelPass =>
      "Pass (etiqueta)";
  @override
  String get koppelDrukKnoppen =>
      "Pulsa ahora a la vez durante 1 segundo los botones WLAN y Wireless de tu pasarela. La app está esperando.";
  @override
  String get koppelKnoppenTeLaat =>
      "No se pulsaron los botones. Toca Probar otra vez.";
  @override
  String get koppelCertAnders =>
      "Este aparato muestra un certificado distinto al de la primera vez. Por eso la app no se conecta a él. ¿Has cambiado el aparato? Desconéctalo y vuelve a conectarlo.";
  @override
  String get koppelGroepWarmtepomp =>
      "Bomba de calor";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Le dice a la app cuánto consume ahora tu bomba de calor y a qué temperatura está tu termo.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Hecho: tu bomba de calor consume ahora $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Hecho: el agua de tu termo está ahora a $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Por internet, con tu propia clave";
  @override
  String get koppelGroepCloudUitleg =>
      "Para marcas que la app no puede leer en tu wifi, o cuando eso no funciona. La clave la creas tú en tu cuenta de la marca.";
  @override
  String get koppelWerktViaInternet =>
      "Funciona por internet: la app lee el servidor de la marca, no el aparato en tu wifi.";
  @override
  String get koppelStapFoxEss =>
      "Inicia sesión en Fox ESS Cloud. En tu centro personal, en la gestión de API, genera una clave API. Elige abajo el servidor en el que inicias sesión y pega la clave. La app solo lee, como mucho una vez por minuto.";
  @override
  String get koppelStapSenec =>
      "Inicia sesión en developer.senec.com con tu cuenta de SENEC. Suscríbete allí a un producto; así obtienes una clave de suscripción. Pégala abajo. La app solo lee, como mucho una vez por minuto.";
  @override
  String get koppelStapVictronVrm =>
      "¿No funciona la conexión con tu GX en tu wifi, o no estás en casa? Entonces crea un access token en VRM y pégalo abajo. La app solo lee, como mucho una vez por minuto.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Los datos van del servidor de $merk directamente a este teléfono, con tu propia clave. No hay ningún servidor nuestro en medio. La clave se queda solo en este teléfono, en su almacenamiento seguro. ¿Quieres parar? Desconecta aquí, o borra la clave en tu cuenta de $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Ten a mano: una clave que creas tú en tu cuenta de $merk.";
  @override
  String get koppelCloudSleutel =>
      "Tu propia clave";
  @override
  String get koppelKiesInstallatie =>
      "Tienes más de una instalación en VRM. Elige abajo cuál lee la app; se prueba enseguida.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "La clave no funciona (o ya no). Crea una nueva en tu cuenta de $merk, pégala aquí y toca Probar.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$nieuw sustituirá a $oud. La app lee un aparato de cada tipo.";
  @override
  String get koppelAdresKloptNiet =>
      "Esta dirección no es correcta. Se parece a 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Tu clave funciona, pero en tu cuenta de $merk no hay ningún sistema. Crea la clave en la cuenta a la que pertenece tu instalación.";
  @override
  String get koppelFoxServerNakijken =>
      "¿Elegiste arriba el servidor en el que inicias sesión?";
  @override
  String get koppelViaInternetKort =>
      "por internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "La clave se borró de este teléfono. Bórrala también en tu cuenta de $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "¿Desconectar?";
  @override
  String get koppelOntkoppelUitleg =>
      "La app deja de leer y borra la clave o la contraseña de este teléfono. Puedes volver a conectar más tarde.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "La app deja de leer. Puedes volver a conectar más tarde.";
  @override
  String get koppelToonSleutel =>
      "Mostrar texto";
  @override
  String get koppelVerbergSleutel =>
      "Ocultar texto";
  @override
  String get koppelOpslaanVraag =>
      "La prueba salió bien. ¿Quieres guardar este aparato antes de volver?";
  @override
  String koppelGekoppeld(String label) =>
      "Conectado: $label. La app muestra ahora tus mediciones reales.";
  @override
  String get koppelTestBezig =>
      "Probando…";
  @override
  String get koppelNietOpIphone =>
      "Esta marca aún no funciona en iPhone. La app no la lee aquí.";
  @override
  String get koppelIntroCloud =>
      "Conecta tu contador, inversor, batería, cargador del coche o bomba de calor. Entonces la app muestra lo que de verdad generas y usas ahora. La app solo lee: la mayoría de las marcas en tu propio wifi, unas pocas por internet con tu propia clave.";
  @override
  String get koppelProefUitlegCloud =>
      "Nuevo: la app solo lee, en tu propio wifi o por internet con tu propia clave. Un informe de prueba nos ayuda.";
  @override
  String get koppelSerienummerKort =>
      "Escribe el número de serie completo de tu PVS, como en la etiqueta.";
  @override
  String get koppelGekoppeldKort =>
      "conectado";
  @override
  String koppelGeluktWatt(String w) =>
      "Hecho: tu contador dice ahora $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Marcas encontradas: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "El servidor de la marca no responde ahora. ¿Tienes internet? Vuelve a intentarlo dentro de unos minutos.";
  @override
  String get onlineApparaatCloud =>
      "Tu aparato conectado, a través del servidor de la marca";
  @override
  String get onlineStuurtSleutel =>
      "Enviado: tu propia clave para esa marca. De vuelta: las mediciones de tu aparato.";
  @override
  String get eigenPrijsTitel =>
      "Tu propio precio de la luz";
  @override
  String get eigenPrijsNiet =>
      "Con tu propia cuenta de Tibber";
  @override
  String get eigenPrijsUitleg =>
      "¿Tienes un contrato dinámico con Tibber? Entonces inicia sesión con tu propia cuenta de Tibber. La app planifica entonces con tu propio precio por cuarto de hora, todo incluido. Es una beta, solo en versiones de prueba.";
  @override
  String get eigenPrijsWaarom =>
      "¿Por qué?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Los precios van de Tibber directamente a este teléfono. No hay ningún servidor nuestro en medio. Tu sesión se queda cifrada en este teléfono. ¿Quieres dejarlo? Toca aquí Desconectar: la app borra entonces tu sesión y tus precios. Si activas la copia de seguridad cifrada de las claves de los aparatos, tu sesión va en la copia, cifrada con tu frase de contraseña. Para retirar del todo tu permiso, hazlo en tu cuenta de Tibber.";
  @override
  String get eigenPrijsInloggen =>
      "Iniciar sesión en Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Después de iniciar sesión llegas a una página de SunMoment. Copia la dirección de esa página y pégala aquí.";
  @override
  String get eigenPrijsPlakVeld =>
      "Dirección después de iniciar sesión";
  @override
  String get eigenPrijsKoppel =>
      "Conectar";
  @override
  String get eigenPrijsGekoppeld =>
      "Conectado. La app planifica con tu propio precio.";
  @override
  String get eigenPrijsBron =>
      "Fuente: Tibber (tu propio contrato)";
  @override
  String get eigenPrijsOntkoppel =>
      "Desconectar";
  @override
  String get eigenPrijsOpnieuw =>
      "Vuelve a iniciar sesión en Tibber para seguir usando tu propio precio.";
  @override
  String get eigenPrijsFout =>
      "No se pudo conectar. Vuelve a iniciar sesión y pega la nueva dirección.";
  @override
  String get eigenPrijsKiesHuis =>
      "¿Qué vivienda?";
  @override
  String get eigenPrijsGeenHuis =>
      "No hay ninguna vivienda en tu cuenta de Tibber.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Tu propio precio es negativo ${isToday ? "hoy" : "mañana"} de $van a $tot: te pagan por la electricidad que uses entonces. Si algo tiene que funcionar de todos modos, ponlo entonces.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Tu propio precio es negativo ahora, hasta ${_las(tot)}: te pagan por la electricidad que uses. Si algo tiene que funcionar de todos modos, ponlo ahora.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Tus precios se conocen hasta $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Tus precios de hoy se conocen. Los de mañana suelen llegar a lo largo de la tarde.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Tus precios de hoy y mañana se conocen.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Todavía no han llegado precios de Tibber. La app lo volverá a intentar más tarde.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Tu precio de Tibber está en $munt. La app aún no admite esa moneda, así que planifica sin tu propio precio.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Tu precio de Tibber está en $munt, pero aquí la app calcula en $hier. Por eso planifica sin tu propio precio.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Esta no es la dirección tras iniciar sesión. Copia la dirección de la página de SunMoment y pégala aquí.";
  @override
  String get eigenPrijsGeweigerd =>
      "No diste permiso a Tibber. No se ha conectado nada.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Ahora no se puede contactar con Tibber. Vuelve a intentarlo en un momento con la misma dirección.";
  @override
  String get eigenPrijsPlakken =>
      "Pegar";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "¿Desconectar?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "La app borra tu sesión de Tibber y tus precios en este teléfono. Después vuelve a planificar sin tu propio precio.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Con los precios de $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Fuente: $bron (en tu casa)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planificar con los precios de $bron";
  @override
  String get thuisPrijsVoor =>
      "La app planifica entonces con estos precios, no con los precios por hora que busca ella misma.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "La app lee tus precios de la luz en tu propio wifi, directamente de $bron. Se quedan en este teléfono. La app toma el precio tal como lo da $bron. ¿No incluye impuestos ni margen? Entonces los importes de la app tampoco los incluyen.";
  @override
  String thuisPrijsLezen(String bron) =>
      "La app está pidiendo los precios a $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron no da precios. Configura allí primero tu precio de la luz.";
  @override
  String thuisPrijsVast(String bron) =>
      "En $bron el precio es igual todo el día. Por el precio, da igual cuándo enciendas algo.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron pide una contraseña. Así la app no puede leer los precios.";
  @override
  String thuisPrijsBereik(String bron) =>
      "Ahora no se puede contactar con $bron. La app solo puede leer los precios en casa, en tu propio wifi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "La app no puede leer la respuesta de $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron da los precios en $munt. La app no puede planificar con esa moneda.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron da los precios en $munt, pero aquí la app calcula en $hier. Comprueba que la moneda en $bron es la correcta.";
  @override
  String get thuisPrijsDagNiet =>
      "Los precios de este día aún no están en este teléfono.";
  @override
  String get thuisPrijsOpen =>
      "Abre la app en casa, en tu propio wifi. Entonces los recoge.";
  @override
  String get onlineEigenPrijs =>
      "Tu propio precio de la luz, en Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Enviado: tu propio inicio de sesión de Tibber. De vuelta: tus propios precios.";
  @override
  String get onlineViaInternet =>
      "Un aparato que conectaste por internet, con tu propia clave, sí aparece en esta lista.";
  @override
  String get koppelGroepLaadpaal =>
      "Cargador";
  @override
  String koppelGeluktLaden(String kw) =>
      "Hecho: tu cargador está cargando ahora a $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Se queda solo en este teléfono, en su almacenamiento seguro.";
  @override
  String get koppelApparaatId =>
      "ID del dispositivo";
  @override
  String get koppelWachtwoord =>
      "Contraseña";
  @override
  String get koppelWachtwoordAlsAan =>
      "Contraseña (solo si está activada)";
  @override
  String get koppelGebruiker =>
      "Nombre de usuario";
  @override
  String get koppelMeetwaarde =>
      "Valor";
  @override
  String get koppelMeetwaardeHulp =>
      "Vacío para un enchufe. Para un lector de contador, por ejemplo SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Escribe primero la clave o la contraseña.";
  @override
  String koppelGeluktAf(String kw) =>
      "Hecho: tu contador dice que ahora tomas $kw\u00A0kW de la red.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Hecho: tu inversor dice que tus placas dan ahora $kw\u00A0kW.";
  @override
  String get koppelGelukt =>
      "Hecho: el aparato responde.";
  @override
  String get koppelStapHomeWizard =>
      "Activa la API local de tu contador P1 en la app de HomeWizard.";
  @override
  String get koppelStapFronius =>
      "¿Tienes un Fronius GEN24? Abre la página web de tu inversor, ve a Comunicación → Solar API y actívala. Si no puedes, pregunta a tu instalador.";
  @override
  String get koppelApiUit =>
      "La API local sigue desactivada.";
  @override
  String get koppelNietBereikbaar =>
      "No se puede conectar. ¿Estás en casa con tu wifi?";
  @override
  String get koppelToestemming =>
      "¿Puede la app usar tu red de casa? Activa Red local en Ajustes → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Este aparato da una respuesta que la app no conoce. ¿Es correcta la marca que elegiste? Entonces envíanos el informe de prueba de abajo.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Este dispositivo pide una contraseña. La app no inicia sesión, así que por ahora no puede leerlo.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Este dispositivo pide una contraseña o un token. Escríbelo abajo y toca Probar de nuevo.';
  @override
  String get amKoppelBezet =>
      'El dispositivo responde, pero otras apps lo están leyendo ahora. Vuelve a intentarlo en un minuto.';
  @override
  String get amKoppelMeterPin =>
      'Tu WattWächter aún no recibe el valor de potencia de tu contador. ¿Está en el puerto óptico del contador? Si sigue sin dar nada, desbloquea primero el PIN de tu contador.';
  @override
  String get amKoppelEsphomeNamen =>
      'Tu lector ESPHome no tiene sensores con los nombres «Power Consumed» y «Power Produced». La app solo lee esos nombres, como los tiene el SlimmeLezer.';
  @override
  String get amKoppelLocalNaam =>
      '¿No funciona con el nombre? Escribe entonces la dirección IP; la encuentras en tu router.';
  @override
  String get amKoppelShellyGeenEm =>
      'Este Shelly no tiene un medidor de energía que la app lea. La app lee un Shelly EM, 3EM, Pro 3EM, Pro EM o EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'El dispositivo responde, pero ahora no recibe datos de tu contador. ¿Está bien conectado al puerto del contador? Vuelve a intentarlo en un minuto.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant responde, pero tu panel de Energía aún no conoce la red, las placas ni la batería. Configúralos allí y toca Probar de nuevo.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'La app no encuentra ese valor en tu dispositivo Tasmota. Sí da: $paden. Escribe uno de ellos en Valor.';
  @override
  String get koppelGeenThuisAdres =>
      "Esta no es una dirección de tu propio wifi. La app no envía nada allí.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Electrodomésticos con Home Connect (beta)";
  @override
  String get hcUitleg =>
      "Para Bosch, Siemens, Neff, Gaggenau y Constructa. La app ve cuándo termina tu lavadora, secadora o lavavajillas.";
  @override
  String get hcWaarom =>
      "Inicias sesión en la página de Home Connect, en tu navegador. La app nunca ve tu contraseña. La clave queda en este teléfono. Solo si activas la copia de seguridad cifrada de las claves de los aparatos, va en la copia, cifrada con tu frase de contraseña. La app solo pone algo en marcha cuando tú tocas.";
  @override
  String get hcKoppel =>
      "Conectar Home Connect";
  @override
  String get hcCodeUitleg =>
      "Inicia sesión en la página de Home Connect. ¿Pide un código? Escribe este código:";
  @override
  String get hcOpenPagina =>
      "Abrir la página";
  @override
  String get hcKopieerCode =>
      "Copiar el código";
  @override
  String get hcWachten =>
      "Esperando a que inicies sesión…";
  @override
  String get hcVerlopen =>
      "El código ha caducado. Inténtalo de nuevo.";
  @override
  String get hcGeweigerd =>
      "No diste permiso. No se ha conectado nada.";
  @override
  String get hcGekoppeld =>
      "Conectado con Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect no muestra ninguna lavadora, secadora ni lavavajillas.";
  @override
  String get hcKiesMachine =>
      "¿Qué máquina es esta?";
  @override
  String get hcNietGekozen =>
      "Aún sin elegir. Toca para elegir.";
  @override
  String get hcOntkoppelVraag =>
      "La clave de Home Connect se borra de este teléfono. Tus máquinas no notan nada. El permiso que diste sigue vigente en Home Connect hasta que lo retires allí.";
  @override
  String hcKlaarOm(String tijd) =>
      "Termina a ${_las(tijd)} (según tu máquina)";
  @override
  String hcStartOm(String tijd) =>
      "Empieza a ${_las(tijd)} (según tu máquina)";
  @override
  String hcNaAdvies(String duur) =>
      "Eso es $duur más tarde de lo aconsejado.";
  @override
  String hcVoorAdvies(String duur) =>
      "Eso es $duur antes del consejo.";
  @override
  String get hcZoalsAdvies =>
      "Es justo el consejo.";
  @override
  String get hcGeenEindtijd =>
      "Tu máquina aún no tiene hora de fin.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Poner hora de fin a ${_las(tijd)}";
  @override
  String hcZetStarttijd(String tijd) =>
      "Poner hora de inicio a ${_las(tijd)}";
  @override
  String get hcBevestigTitel =>
      "¿Programar la máquina?";
  @override
  String hcBevestigEind(String tijd) =>
      "Tu máquina inicia más tarde el programa elegido y termina a ${_las(tijd)}.";
  @override
  String hcBevestigStart(String tijd) =>
      "Tu lavavajillas inicia el programa elegido a ${_las(tijd)}.";
  @override
  String get hcInstellen =>
      "Programar";
  @override
  String get hcNietVerbonden =>
      "Tu máquina no está conectada a Home Connect ahora.";
  @override
  String get hcBedieningUit =>
      "Activa el control remoto en la máquina.";
  @override
  String get hcStartUit =>
      "Activa el inicio remoto en la máquina. Sigue activo unas 24\u00A0horas.";
  @override
  String get hcLokaalBezig =>
      "Alguien usa ahora los botones de la máquina. Inténtalo dentro de un momento.";
  @override
  String get hcNietKlaar =>
      "Tu máquina no está lista para empezar. Enciéndela y cierra la puerta.";
  @override
  String get hcGeenProgramma =>
      "Primero elige un programa en la máquina.";
  @override
  String get hcGelukt =>
      "Hecho. Tu máquina está programada.";
  @override
  String hcFout(String tekst) =>
      "Home Connect indica: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect no está disponible ahora. Inténtalo más tarde.";
  @override
  String get hcOpnieuwKoppelen =>
      "La conexión ya no funciona. Vuelve a conectar Home Connect.";
  @override
  String get hcVernieuw =>
      "Leer de nuevo";
  @override
  String get hcStaatWacht =>
      "Tu máquina espera ahora la hora de inicio.";
  @override
  String get hcStaatDraait =>
      "Tu máquina está funcionando ahora.";
  @override
  String get hcGeenStarttijd =>
      "Tu máquina aún no indica hora de inicio. Mira en la máquina si la hora está puesta.";
  @override
  String get hcNietInAccount =>
      "Esta máquina ya no está en tu cuenta de Home Connect.";
  @override
  String hcVoegEerstToe(String machines) =>
      "En Home Connect: $machines. Añádelos primero a tus aparatos en la app.";
  @override
  String get hcOpslagSlot =>
      "Ahora no se puede leer el almacenamiento seguro de tu teléfono. Desbloquea el teléfono y vuelve a intentarlo.";
  @override
  String get hcOntkoppelTitel =>
      "¿Desconectar?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: tu lavadora, secadora o lavavajillas (solo versión de prueba)";
  @override
  String get onlineStuurtHomeConnect =>
      "Enviado: tu clave de Home Connect, y la hora cuando la programas.";
  @override
  String liveOver(String kw) =>
      "Ahora sobran $kw\u00A0kW: buen momento para encender algo.";
  @override
  String liveVanNet(String kw) =>
      "Ahora tomas $kw\u00A0kW de la red.";
  @override
  String livePanelen(String kw) =>
      "Tus placas dan ahora $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Tu coche se está cargando a $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Tus coches se están cargando juntos a $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Esa carga viene ahora de la red, en una hora cara.";
  @override
  String get liveWachtAlsHetKan =>
      "Ahora tus placas producen mucho menos de lo previsto. Espera si puedes.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Medido ahora: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Tu batería está al ${percent(pct)}.";
  @override
  String get liveBatterijVol =>
      "Batería llena: lo que enciendas ahora viene del sol.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Gráficos";
  @override
  String get grafiekStroom =>
      "Electricidad";
  @override
  String get grafiekGisteren =>
      "Ayer";
  @override
  String get grafiekZon =>
      "Sol, medido";
  @override
  String get grafiekZonVerwacht =>
      "Sol, previsto";
  @override
  String get grafiekVanNet =>
      "De la red";
  @override
  String get grafiekNaarNet =>
      "A la red";
  @override
  String get grafiekHuis =>
      "Casa";
  @override
  String get grafiekHuisUitleg =>
      "La casa está calculada: red más sol más batería.";
  @override
  String get grafiekBesteUren =>
      "Mejores horas";
  @override
  String get grafiekPrijzen =>
      "Precios de la luz";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Más alto es más caro. Ves los importes cuando pones tu propio precio por kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Bajo la línea, el precio es menor que cero.";
  @override
  String get grafiekBatterij =>
      "Batería";
  @override
  String get grafiekApparaten =>
      "Aparatos";
  @override
  String get grafiekAuto =>
      "Carga del coche";
  @override
  String get grafiekWarmtepomp =>
      "Bomba de calor";
  @override
  String get grafiekPerDag =>
      "Por día";
  @override
  String get grafiek7Dagen =>
      "7 días";
  @override
  String get grafiek30Dagen =>
      "30 días";
  @override
  String get grafiekAlleenOpen =>
      "Medido mientras la app estaba abierta.";
  @override
  String get grafiekGeenMeting =>
      "Los gráficos medidos aparecen cuando conectas un contador, un inversor o una batería.";
  @override
  String get grafiekNogNiets =>
      "Aún no hay nada que mostrar.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Sol: máximo $kw a ${_las(tijd)}.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "De la red $vanNet, a la red $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Batería ahora $nu, mínimo $laag, máximo $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: máximo $kw, hoy $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Sol $zon, de la red $vanNet, a la red $naarNet.";
  @override
  String get grafiekNu =>
      "Ahora";
  @override
  String get grafiekGoedkoopsteUur =>
      "Hora más barata";
  @override
  String get grafiekDeelsGemeten =>
      "Medido en parte";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct autoconsumido";
  @override
  String get grafiekGemiddeldPerDag =>
      "Media diaria";
  @override
  String get grafiekGemiddeld =>
      "Media";
  @override
  String get grafiekSamenVandaag =>
      "Total hoy";
  @override
  String get grafiekTotNu =>
      "Hasta ahora";
  @override
  String get grafiekNietGemeten =>
      "No medido";
  @override
  String get grafiekToonTabel =>
      "Ver como tabla";
  @override
  String get grafiekVerbergTabel =>
      "Ocultar tabla";
  @override
  String get grafiekKTijd =>
      "Hora";
  @override
  String get grafiekKDag =>
      "Día";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Medido por tu $bron a ${_las(tijd)}";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Mientras tengas balance neto, la hora no ahorra dinero."
        : "Mientras tengas balance neto, usar en casa tu electricidad solar solo vale los costes de vertido: ${approx(kosten)} por kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu A partir de $vanaf, usarla en casa vale ${approx(later)} por kWh más que verterla a la red.";
  }
  @override
  String opDag(int weekday) => const ['el lunes', 'el martes', 'el miércoles', 'el jueves', 'el viernes', 'el sábado', 'el domingo'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Tu teléfono bloquea las notificaciones de SunMoment.";
  @override
  String get betalingNogVerwerkt => "Tu pago todavía se está procesando. Puede tardar un poco.";
  @override
  String get betalingNogVerwerktVervolg =>
      "No tienes que volver a pagar. Más tarde, toca «$opnieuwKijken».";
  @override
  String get opnieuwKijken => "Volver a comprobar";
  @override
  String get winkelBezig => "Procesando, un momento…";
  @override
  String get terugbetaaldTekst => "La versión completa está desactivada: la tienda ya no muestra tu compra. Esto pasa después de un reembolso o si la tienda tiene abierta otra cuenta.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Hoy la hora ya no importa.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Barato mañana: $venster.";
  @override
  String get geenWeerbericht => "Sin previsión";
  @override
  String get geenWeerberichtTekst => "Cuando vuelva a funcionar, verás tu momento.";
  @override
  String get meldTochThuistijd => "Avisar igualmente, en la hora de casa";
  @override
  String meldingenTijdThuis(String plaats) => "Los avisos llegan según la hora de $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "A partir de mañana tu batería irá justa. Mejor haz la colada hoy." : "A partir de mañana tu batería irá justa.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Desde mañana: $woord hasta el ${weekdagLang(weekday)} incluido.";
  @override
  String get zonKomtNietOp => "Estos días el sol no sale aquí.";
  @override
  String get gebruikGoedkopeUren => "Usa las horas baratas.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Espera a mañana." : "Espera al ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "¿Tiene que ser hoy? $venster." : "¿Tiene que ser mañana? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen días gratis; después, un solo pago si quieres.";
  @override
  String get kiesEerstPlaats => "Elige primero tu localidad.";
  @override
  String get kiesPlaatsUitLijst => "Toca tu localidad en la lista.";
  @override
  String get zonVoorbijVandaag => "El sol de hoy ya ha pasado.";
  @override
  String get zonnigsteUrenVoorbij => "Las horas de más sol de hoy ya han pasado.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Queda $days día gratis', other: 'Quedan $days días gratis');
  @override
  String get weerKort => "Tiempo: servicio meteorológico alemán (DWD)";
  @override
  String get prijsRedenMinstDuur => "El momento menos caro que encaja.";
  @override
  String get jaMeldHetMe => "Sí, avísame";
  @override
  String get eenPrijsAnders =>
      "¿Otro contrato? Cámbialo aquí.";
  @override
  String get alElders => "¿Ya usas SunMoment en otro sitio?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Lo menos caro";
  @override
  String landVraagTarief(String naam, String uren) =>
      "¿Tienes esta tarifa: $naam? Barato: $uren.";
  @override
  String get landVraagDureUren =>
      "¿La luz te cuesta más a horas fijas?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Mañana, menos sol.";
  @override
  String get rekenhulpTitel => "¿Cuánto vale tu propia electricidad?";
  @override
  String get rekenhulpUitleg => "Indica cuánto cuesta un kWh de la red y cuánto te pagan por un kWh que viertes. Así ves cuánto vale un kWh de tu propio tejado.";
  @override
  String get zelfGebruikGeenWinst => "Con tu tarifa, consumir tu propia energía no ahorra dinero. La hora no importa.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Aquí tu electricidad solar vale más si la viertes a la red. Por eso tus aparatos van en las horas más baratas, no con el sol.";
  @override
  String get boilerOpPrijs =>
      "Termo: deja que caliente en las horas más baratas, no con el sol. Tu electricidad solar vale más si la viertes a la red.";
  @override
  String get zonGelijkPrijsTelt =>
      "Aquí tu electricidad solar vale al menos lo mismo si la viertes a la red. Por eso tus aparatos van en las horas más baratas, no con el sol.";
  @override
  String get boilerOpPrijsGelijk =>
      "Termo: deja que caliente en las horas más baratas, no con el sol. Tu electricidad solar vale al menos lo mismo si la viertes a la red.";
  @override
  String get zonAllesVerkocht =>
      "Toda tu electricidad solar se vende. Lo que usas en casa viene de la red. La hora no importa para tu factura.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Aquí la electricidad que viertes a la red vale más de lo que cuesta la de la red. Mejor enciende tus aparatos cuando el sol no da en tus placas, por ejemplo después de la puesta de sol${rond == null ? '' : ' (hacia las $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Mejor después de la puesta de sol';
  @override
  String autoMorgenZon(String kwh) =>
      "Mañana tu tejado le dará al coche unos $kwh\u00A0kWh. Esta noche, carga solo lo que necesites mañana por la mañana.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "bici eléctrica", 'laptop' => "portátil", 'phone' => "móvil o batería externa", 'tools' => "baterías de herramientas", 'mower' => "robot cortacésped", _ => id };
  @override
  String get kleineApparatenVraag => "¿Qué te gusta cargar con energía solar?";
  @override
  String get kleineApparatenUitleg => "La pantalla Hoy te dirá cuándo tus placas dan suficiente para ello. La potencia de cada cargador es una estimación.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "De $van a $tot tus placas dan suficiente para: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Kit solar de balcón";
  @override
  String get salderenKlopt => "Correcto";
  @override
  String get salderenAnders => "En mi caso es distinto";
  @override
  String get salderenToch => "¿Quieres aun así usar tu propio sol?";
  @override
  String get salderenDagzinAan => "Mostrar el mejor momento";
  @override
  String get huisgenootVraag => "¿Vives con alguien? Conecta su teléfono: así los dos veis lo que ya está en marcha.";
  @override
  String get autoThuisVraag => "¿Cuándo está el coche en casa durante el día?";
  @override
  String get autoAlleenWeekend => "Solo el fin de semana";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Poco sol hoy. Espera al $dag." : "Poco sol mañana. Espera al $dag.";
  @override
  String batterijNietGerekend(String waar) => "Calculado sin batería doméstica. ¿Tienes una? Añádela en $waar.";
  @override
  String salderenZin(String plaats) =>
      "En $plaats sueles tener balance neto: lo que viertes se descuenta de lo que consumes. La hora cambia entonces poco tu factura.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => '¿Cuándo quieres saberlo?';
  @override
  String get wanneerOchtend => 'Por la mañana';
  @override
  String get wanneerAvond => 'La noche anterior';
  @override
  String get wanneerMoment => 'Cuando llegue el momento';
  @override
  String get wanneerAllebei => 'Por la mañana y la noche anterior';
  @override
  String get wanneerMomentUitleg => 'El aviso llega cuando hay que encender el aparato.';
  @override
  String get kanaalDag => 'Aviso del día';
  @override
  String get kanaalDagUitleg => 'El mejor momento para tus aparatos';
  @override
  String get stilVraag => 'La app estuvo en silencio porque no la abriste en un tiempo. ¿Estabas fuera?';
  @override
  String get stilTerug => 'Sí, ya he vuelto';
  @override
  String get stilGeen => 'Mejor sin avisos';
  @override
  String get ietsAnders => '¿Otra cosa?';
  @override
  String get balkonsetTelt => 'Un kit solar de balcón también cuenta.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Poco sol hoy. Barato: $venster.' : 'Poco sol mañana. Barato: $venster.';
  @override
  String get proefVoorbijGrijs => 'Tu prueba ha terminado. Hoy no te pierdes nada: hay poco sol.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Sol $window.';
  @override
  String redenWisselend(String window) => 'Sol y nubes: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      '¿Lo programas más tarde? Elige el ajuste con el que arranque hacia ${_las(tijd)}.';
  @override
  String laatRondStarten(String tijd) => 'Haz que arranque hacia ${_las(tijd)}';
  @override
  String get timerWeetNietUitleg =>
      '¿No sabes qué temporizador tiene tu máquina? La app te dice a qué hora debe arrancar.';
  @override
  String regelTimerAanname(String uren) =>
      'La app supone que tu temporizador se puede programar con $uren de antelación como máximo.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Más';
  @override
  String get grpPlaatsPanelen => 'Lugar y placas';
  @override
  String get grpMeldingenThuis => 'Avisos y casa';
  @override
  String get tipsTitel => 'Consejos';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Aquí te pagan por tu electricidad solar más de lo que cuesta la electricidad de la red, así que usarla tú no te ahorra dinero. Por eso la app no muestra ningún importe.';
  @override
  String get maandBlokken =>
      'Aquí tu precio depende de cuánta electricidad usas al mes, no de la hora.';
  @override
  String get gratisTot24Kwh =>
      'En estas horas son gratis como máximo 24\u00A0kWh al día. Por encima pagas la tarifa más barata de las otras horas. Míralo en tu contrato.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Sigues con balance neto hasta $jaar. Hasta entonces la hora cambia poco tu factura. Después: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Sigues con balance neto hasta $jaar. En «$tariefTerugKort», escribe lo que tu comercializadora te paga por cada kWh que viertes. Eso cuenta desde $jaar. ¿No lo sabes? Deja el campo vacío.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} consumidos";
  @override
  String extraTijdstipKwh(String kwh) =>
      "De ellos, $kwh extra gracias a la hora";
  @override
  String waaromGebruikt(String kwh) =>
      "Este ciclo consume $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Si lo enciendes ahora, funciona totalmente con sol."
      : pct >= 50
          ? "Si lo enciendes ahora, funciona sobre todo con sol."
          : "Si lo enciendes ahora, funciona en parte con sol.";
  @override
  String get faqTitel =>
      "Preguntas frecuentes";
  @override
  String get faqNietErbij =>
      "¿No está tu pregunta? Envíanos un mensaje.";
  @override
  String get faqAlleenEngels =>
      "Por ahora, estas respuestas están en inglés.";
  @override
  String get aannameThuis =>
      "La app supone que hay alguien en casa durante el día.";
  @override
  String kloptNietPad(String a, String b) =>
      "¿No es así? Cámbialo en $a → $b.";
  @override
  String get perWeekAanname =>
      "Son cantidades habituales; no las has escrito tú. ¿No es así? Toca «$voorstelAanpassen».";
  @override
  String get perWeekUitleg =>
      "Con estas cantidades, la app elige para cada aparato los días más soleados de la semana. El plan de hoy no cambia. Un guion (–) significa: aún no hay cantidad, así que no hay propuesta semanal para ese aparato.";
  @override
  String get tijdAanpassen =>
      "Cambiar la hora";
  @override
  String get anderMoment =>
      "Puesto en marcha a otra hora";
  @override
  String get anderMomentUitleg =>
      "Elige la hora. La app cuenta el sol de ese momento.";
  @override
  String dagMeesteZon(String venster) =>
      "Más sol hacia $venster.";
  @override
  String get dagPlanKomt =>
      "El plan con horas llega el día anterior, en «$morgen».";
  @override
  String get zonKaartWaarom =>
      "Sin placas, el sol no cambia nada en tu factura. La app no sabe si va a llover.";
  @override
  String get plaatsGeenPostcode =>
      "No se puede buscar por código postal. Escribe el nombre de tu localidad o de una más grande cercana.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: en una cubierta plana, inclinadas sobre una estructura. $dakPlatLiggend: las placas están realmente tumbadas.";
  @override
  String widgetStart(String tijd) =>
      "inicio $tijd";
  @override
  String get eenHuisgenoot =>
      "alguien de tu hogar";
  @override
  String get terugOpDieTelefoon =>
      "Solo se puede deshacer en ese teléfono.";
  @override
  String get zelfInvullen =>
      "No, lo relleno yo";
  @override
  String get proefAppleVraagt =>
      "Después, Apple te pedirá que confirmes una compra gratuita. No pagas nada.";
  @override
  String proefStartIosLater(int dagen) =>
      "En iPhone y iPad, la prueba la inicias tú con el botón «${proefStartKnop(dagen)}» en $instellingen → $volledigTitel. Nunca se te cobra nada automáticamente.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Escríbenos desde $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Ver la versión completa";
  @override
  String get typJePlaats =>
      "Escribe tu localidad";
  @override
  String get geenGpsRegel =>
      "La app no te pide tu ubicación. Escribe tu localidad y listo.";
  @override
  String get huisgenootStart =>
      "¿Alguien de tu hogar ya usa SunMoment? Escanea o pega el código";
  @override
  String get huisgenootStartGeen =>
      "La conexión está hecha. Los ajustes de tu hogar aún no han llegado. Responde aquí a las preguntas.";
  @override
  String get huisgenootStartOffline =>
      "No hay internet. Inténtalo de nuevo más tarde o responde tú las preguntas.";
  @override
  String herinnerMeOm(String tijd) =>
      "Recuérdamelo a ${_las(tijd)}";
  @override
  String herinneringGezet(String tijd) =>
      "Recibirás una notificación a ${_las(tijd)}.";
  @override
  String get gewoneDagLabel =>
      "No hay previsión del tiempo: este es un día normal de esta época del año.";
  @override
  String get verwachtingTeOud =>
      "Tu última previsión tiene más de tres días, así que ya no se usa.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Programa el temporizador a $uren · termina hacia ${_las(tijd)}";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Programa el temporizador a $uren · arranca hacia ${_las(tijd)}";
  @override
  String get andersMenu =>
      "Otra hora";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Hoy no hay notificación: es correcto. Un día con suficiente sol volverás a tener noticias de la app."
          : "Hoy no hay notificación: es correcto. Volverás a tener noticias de la app el primer día con suficiente sol. Previsto: $dag.";
  @override
  String get exportWeetJe =>
      "¿Sabes cuánta electricidad vertiste a la red el año pasado? Así la app calcula con más precisión.";
  @override
  String get invullen =>
      "Rellenar";
  @override
  String get welkomKlein =>
      "Sin cuenta · unas pocas preguntas cortas";
  @override
  String get instellingenBewaard =>
      "Tus ajustes están guardados.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Hacia esta hora da mucho sol en tus placas. Así este ciclo funciona ${bijnaAlles ? 'casi por completo' : 'en gran parte'} con tu propia electricidad.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Echo en falta (pon una x entre los corchetes):\n[ ] precios por hora en mi país\n[ ] cargar la batería doméstica desde la red\n[ ] otra cosa:\n";
  @override
  String get huisNogEenTelefoon =>
      "Conectar otro teléfono";
  @override
  String get huisWatGedeeld =>
      "¿Qué se comparte?";
  @override
  String get huisTelefoonNaam =>
      "¿Cómo se llama este teléfono?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Solo tu hogar ve este nombre. Por ejemplo: Ana.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Conectado con: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Aún por hacer en este teléfono";
  @override
  String get nieuweTelefoonUitleg =>
      "Algunas cosas no van en el archivo. Puedes resolverlas aquí.";
  @override
  String get nieuweTelefoonHuis =>
      "¿Tenías tu hogar conectado? Si aún puedes, desconecta primero tu teléfono antiguo. Después vuelve a conectar este teléfono.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Conectar este teléfono";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "A partir del ${datumKort(eind)} recibirás menos por la electricidad que viertes a la red. Entonces es cuando más te ayuda esta app.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Hoy' : 'Mañana'}, $venster, la electricidad es mucho más cara de lo habitual.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Hoy' : 'Mañana'} la hora cambia poco.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Entre ${_las(van)} y ${_las(tot)}, verter a la red te cuesta dinero. En esas horas, usa tú toda la electricidad que puedas.";
  @override
  String get uurWilIk =>
      "Dinos que lo quieres";
  @override
  String get contractCheckAuto =>
      "El coche no se cuenta. En tu caso es probablemente lo que más diferencia marca.";
  @override
  String get contractCheckGroot =>
      "La batería doméstica y la bomba de calor no cuentan. El resultado solo trata de la lavadora, el lavavajillas y la secadora.";
  @override
  String get tariefStaatOp =>
      "Está en tu factura anual.";
  @override
  String tariefResultaat(String gap) =>
      "Usar en casa tu electricidad solar vale ahora ${approx(gap)} por kWh más que verterla a la red.";
  @override
  String get exportPerUur =>
      "Recibo un precio distinto cada hora por lo que vierto a la red";
  @override
  String get exportPerUurUitleg =>
      "La app calcula entonces hora a hora con el precio de mercado. No conoce los cargos ni recargos de tu comercializadora: el importe es una estimación. ¿Recibes un precio fijo por lo que viertes a la red? Entonces déjalo desactivado.";
  @override
  String get uurTerugGeenBedrag =>
      "Recibes un precio distinto cada hora por lo que viertes a la red. La app solo puede calcular el importe de hoy, con los precios de hoy y tu propio precio por kWh. Por eso aquí ves kWh y no un importe.";
  @override
  String somUurTerug(String gap) =>
      "Recibes un precio distinto cada hora por lo que viertes a la red. La app compara con un momento normal del día: tu propio precio, de media durante el día, menos el precio de mercado en las horas de sol, según cuánto sol haya entonces. Hoy son $gap por kWh. La app no conoce los cargos de tu comercializadora por verter a la red.";
  @override
  String get tariefKostenHoe =>
      "¿Cómo pagas los costes de vertido?";
  @override
  String get tariefKostenPerKwh =>
      "Por kWh";
  @override
  String get tariefKostenVast =>
      "Importe fijo al mes o por tramo";
  @override
  String get tariefKostenVastUitleg =>
      "Un importe fijo la app no lo cuenta por ciclo: un lavado con sol no lo cambia. Verter menos sí puede pasarte a un tramo más bajo.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "El resto (${approxKwh(kwh)}) viene de la red." : "El resto (${approxKwh(kwh)}): de $from a $to.";
  @override
  String get autoOp1FaseMeer =>
      "Con 1 fase llega más de tu tejado.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Coche: ${today ? 'hoy' : 'mañana'} sobra poco sol. ¿Tienes que cargar igualmente? Las horas con más sol van de $from a $to.";
  @override
  String get ampMinUitleg =>
      "¿No puedes bajar la intensidad de carga? Elige entonces la misma que arriba.";
  @override
  String get autoDeelsNet =>
      "Una parte viene de la red.";
  @override
  String get autoZelf =>
      "Sí, mi cargador se encarga solo";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Agua caliente: pon el programa de agua caliente de tu bomba de calor de $from a $to.";
  @override
  String get warmtepompTemperatuur =>
      "Elegido por la app: en un día con previsión cuenta la temperatura. A partir de 18\u00A0°C la app no cuenta nada, con heladas toda la potencia y, entre medias, una parte.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "¿El coche sí está en casa? Entonces de $from a $to a $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Tu batería: esta noche ${approxKwh(kwh)}${ochtend ? ', suficiente hasta la mañana' : tot == null ? '' : ', suficiente hasta ${_las(tot)} aprox.'}";
  @override
  String accuVolRond(String tijd) =>
      "Tu batería está llena hacia ${_las(tijd)}. Después tu sol va a la red: ese es el mejor momento para tus aparatos.";
  @override
  String get accuVangtAlles =>
      "Tu batería no se llena: guarda todo lo que sobra de tu sol. Por eso la hora importa poco.";
  @override
  String accuNietVol(String kwh) =>
      "Tu batería no se llena: tu sol le mete ${approxKwh(kwh)}. Lo que pones de día viene directo de tu tejado.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Tu coche y tu termo toman primero ${approxKwh(kwh)} de sol. Eso no entra en tu batería."
          : car
              ? "Tu coche toma primero ${approxKwh(kwh)} de sol. Eso no entra en tu batería."
              : "Tu termo toma primero ${approxKwh(kwh)} de sol. Eso no entra en tu batería.";
  @override
  String get omvormerGrens =>
      "Tu inversor entrega como máximo";
  @override
  String get omvormerGrensUitleg =>
      "Vacío = sin límite. La potencia está en el inversor o en su app.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Es mucho más que todas tus placas juntas ($panels). ¿Es correcto el número? Un error de tecleo cuenta en cada previsión.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Es mucho menos que todas tus placas juntas ($panels). ¿Es correcto el número? La app nunca contará más en un día soleado.";
  @override
  String get basisVerbruik =>
      "Tu casa consume siempre unos";
  @override
  String leegIsAanname(String v) =>
      "Vacío = $v (elegido por la app).";
  @override
  String get avondVerbruik =>
      "Tu casa consume por la tarde-noche unos";
  @override
  String get boilerVermogen =>
      "Potencia de tu termo";
  @override
  String get ogWegVerbruik =>
      "Cuando estoy fuera, por día";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Entre ${_las(van)} y ${_las(tot)} tu kit da ${approx(watt)} más de lo que consume tu casa. Buen momento para: cargar o un aparato de hasta $watt.";
  @override
  String get balkonAllesZelf =>
      "Lo que tu kit da hoy ya lo usa tu propia casa (nevera, router). No tienes que planificar nada para ello.";
  @override
  String get aannamesTitel =>
      "¿Con qué calcula la app?";
  @override
  String get aannameEigen =>
      "Elegido por la app";
  @override
  String get aannameZelf =>
      "Rellenado";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Tu casa sin aparatos: $thuis cuando hay alguien en casa, $weg cuando no hay nadie y de noche.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Inversor: sin límite indicado. La app calcula con la potencia de tus placas." : "Inversor: como máximo $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "De la electricidad de tus placas, el ${percent(pct)} se pierde en cables, inversor y suciedad en las placas. Es el valor estándar de PVGIS (Comisión Europea).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Termo: $kw kW, $duur al día.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Kit solar de balcón: sin potencia indicada. La app calcula con $watt. Es el límite para los kits de balcón, no la potencia de tu propio kit."
          : "Kit solar de balcón: como máximo $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Aquí tu kit puede entregar como máximo $watts vatios en total.";
  @override
  String get stekkerRegelsVerschilt =>
      "Cuántos vatios se permiten y si puedes conectarlo por tu cuenta cambia según el país.";
  @override
  String get stekkerRegelsKnop =>
      "Ver las normas donde vives";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Kit solar de balcón: sin potencia indicada. La app calcula con $watt${usual ? ', el tamaño habitual' : ''}. Los vatios permitidos cambian de un país a otro.";
  @override
  String get aannameBron =>
      "Cifra con fuente";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "En casa durante el día: ${overdag == null ? 'depende del día' : overdag ? 'sí' : 'no'}.${terug == null ? '' : " De vuelta en casa hacia ${_las(terug)}."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "La app cuenta un lavado del lavavajillas como unos $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "La app cuenta un ciclo de la secadora como unos $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "El enlace no se abrió. La dirección está ahora en tu portapapeles.";
  @override
  String get controleTitel =>
      "Cómo comprobarlo tú";
  @override
  String get controleOpbrengst =>
      "Producción del día: compárala con la app de tu inversor.";
  @override
  String get controleNet =>
      "Menos vertido a la red: mira la lectura de tu contador.";
  @override
  String get controleBesparing =>
      "Ahorro: es una estimación. No se puede medir.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Lo que cambias aquí se guarda al momento.';
  @override
  String get planVerandertVraag =>
      'Tu plan va a cambiar. ¿Continuar?';
  @override
  String get doorgaanKnop =>
      'Continuar';
  @override
  String gewijzigd(String wat) =>
      'Cambiado: $wat';
  @override
  String get ongedaanGemaakt =>
      'Deshecho.';
  @override
  String get paneelMinder =>
      'Una placa menos';
  @override
  String get paneelMeer =>
      'Una placa más';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: una vez menos por semana';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: una vez más por semana';
  @override
  String get anderDakVraag =>
      '¿También otro tejado?';
  @override
  String get anderDakJa =>
      'Sí, otro tejado';
  @override
  String get zelfdePanelen =>
      'No, las mismas placas';
  @override
  String get vorigeInstellingenTerug =>
      'Recuperar los ajustes anteriores';
  @override
  String get vorigeInstellingenUitleg =>
      'Recuperas los ajustes de antes de copiarlos. Puedes hacerlo durante 24 horas.';
  @override
  String get terugzetten =>
      'Recuperar';
  @override
  String get allesWissen =>
      'Borrar todo y empezar de nuevo';
  @override
  String get nietAllesGewist =>
      'No se ha podido borrar todo. Vuelve a intentarlo.';
  @override
  String get allesWissenUitleg =>
      'Tus ajustes y tu ahorro en este teléfono se borran. Tu compra se mantiene.';
  @override
  String get wissenKnop =>
      'Borrar';
  @override
  String get nlVoorlichting =>
      'información neerlandesa para consumidores';
  @override
  String get woordenlijstTitel =>
      'Glosario';
  @override
  String get paarDagenWeg =>
      'Estoy fuera unos días…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Balance neto',
            'La electricidad que viertes se descuenta de la que tomas de la red.'),
        ('Costes de vertido',
            'Lo que tu comercializadora cobra por la electricidad que viertes a la red.'),
        ('Wp y kWp',
            'Vatio pico: lo que da una placa solar en una prueba estándar con sol fuerte (1000\u00A0W/m², 25\u00A0°C). Al aire libre suele ser algo menos; en un día frío y despejado, a veces más. 1\u00A0kWp son 1000\u00A0Wp.'),
        ('Inversor',
            'El aparato que hace que la electricidad de tus placas sirva para tu casa.'),
        ('Tarifa de capacidad',
            'También pagas por tu pico de consumo, no solo por el total.'),
        ('Tarifa dinámica',
            'El precio de tu electricidad cambia cada hora o cuarto de hora, según el precio de mercado.'),
        ('Compensación por lo vertido',
            'Lo que te pagan o descuentan por cada kWh que viertes a la red.'),
        ('Ciclo',
            'Una vez que funciona un aparato, por ejemplo un lavado.'),
        ('Tu propio sol',
            'Electricidad de tus propias placas que usas al momento.'),
        ('Precio de mercado',
            'El precio de la electricidad en el mercado, sin impuestos y sin los costes de tu comercializadora.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Ha vuelto el sol';
  @override
  String get meldingenUit => 'Las notificaciones están desactivadas';
  @override
  String get hulpTandwiel =>
      'Aquí «Ajustes» son los ajustes de tu teléfono (la rueda dentada), no los de SunMoment.';
  @override
  String get hulpLaatZien =>
      '¿No lo consigues? Enseña esta pantalla a alguien que te ayude.';
  @override
  String get hulpAndereTelefoons => 'Otros teléfonos';
  @override
  String get testNietGezien => '¿No la has visto?';
  @override
  String get watTeldeMee => 'Lo que se contó';
  @override
  String get weggehaald => 'Quitado';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} de tu ${balkon ? 'kit solar de balcón' : 'tejado'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} más de tu ${balkon ? 'kit solar de balcón' : 'propio tejado'} gracias a esta hora";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Este ciclo recibe ${approxKwh(kwh)} de tu ${balkon ? 'kit solar de balcón' : 'tejado'}: ${approxPercent(pct)} de lo que consume.";
  @override
  String waaromTijdstip(String kwh) =>
      "La diferencia, ${approxKwh(kwh)}, es un extra gracias a la hora. Cuenta como ahorro.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Estos ciclos usan ${approxKwh(kwh)} de los ${withKwh(over)} que sobran.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Previsto ${isToday ? 'hoy' : 'mañana'}: ${approxKwh(kwh)} de tu kit solar de balcón";
  @override
  String get batterijNietOplost =>
      "Lo que tu batería no resuelve: cuando está llena, el resto va a la red. En un día gris no se llena; entonces cuenta el sol directo. Y un ciclo pesado por la noche la vacía antes de la madrugada.";
  @override
  String get batterijNetLaden =>
      "La app todavía no calcula la carga desde la red.";
  @override
  String get batterijNetLadenStand =>
      "¿Se carga de la red por la noche? Entonces indica por la mañana cuánta carga tiene, en «$accuStandVraag».";
  @override
  String get accuBruikbaarHulp =>
      "En la app de tu batería esto suele llamarse reserva. ¿Reserva del ${percent(10)}? Elige ${percent(90)}. ¿La capacidad ya es la parte utilizable? Elige ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Más sobre tu batería";
  @override
  String get onlineThuisnetwerk =>
      "La app lee tus aparatos conectados en tu propia red doméstica mientras la app está abierta. Eso no pasa por internet. Por eso no aparece en esta lista.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "batería" : "batería ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "vacía";
  @override
  String ogTegelLaagst(int pct) =>
      "mínimo ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "hacia ${_las(tijd)}";
  @override
  String ogRendement(int pct) =>
      "De lo que entra en tu batería, vuelve alrededor del ${percent(pct)}. La cifra es de un fabricante de baterías de litio (Tesla Powerwall 3, ficha técnica 2023).";
  @override
  String ogRendementLood(int pct) =>
      "De lo que entra en tu batería de plomo-ácido, vuelve alrededor del ${percent(pct)}. Esa cifra viene de un estudio para el Departamento de Energía de EE. UU. (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Elegido por la app: sin sol tu casa usa $avondKw\u00A0kW por la noche y $nachtKw\u00A0kW de madrugada.${warmtepompKw == null ? '' : " Tu bomba de calor también cuenta después del sol: unos $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Con tu batería doméstica, el ahorro es cuánto menos toma tu casa de la red que con el mismo ciclo en un momento normal (un inicio entre ${_las(van)} y ${_las(tot)}). La app lo calcula cada media hora, con tu batería.";
  @override
  String get geldBatterijOnbekend =>
      "Tienes una batería doméstica, pero la app no sabe su tamaño. Por eso aquí no hay importe. Indica el tamaño en $instellingen → $grpPlaatsPanelen → $grpDak; así la app calcula con tu batería.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "No hace falta";
  @override
  String timerZetVanaf(String tijd) =>
      "Programa el temporizador a partir de ${_las(tijd)}.";
  @override
  String nuNietsMelding(String tijd) =>
      "Ahora no tienes que hacer nada. A ${_las(tijd)} recibirás una notificación.";
  @override
  String get landGewijzigdPrijzen =>
      "País cambiado. Tus precios se han borrado.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Esta traducción aún no se ha revisado. ¿Has visto un error? Avísanos.';
  @override
  String get nogNietNagekeken => 'aún sin revisar';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Con todo incluido, entonces pagas de media $prijs por kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Con todo incluido, entonces te pagan: de media $prijs por kWh.";
  @override
  String get autoNaApparaten =>
      "Empieza a cargar cuando tus otros electrodomésticos hayan terminado, no a la vez.";
  @override
  String get uurprijsGeenBedrag =>
      "Con precios por hora, un kWh vale algo distinto cada hora. La app aún no conoce esos precios para tu zona. Por eso ves kWh y no un importe.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Tu precio durante el ciclo, con todo incluido: de media $prijs por kWh. En un momento normal ($van–$tot) ese día: de media $gewoon.";
  @override
  String get tipEigenDroger =>
      "Calculado con tu secadora (mira $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Con placas, la app planifica con tu propio sol: en las horas de sol tu propia electricidad es la más barata. Los días grises, mira en la app de tu comercializadora.";
  @override
  String get uurGeenLeverancier =>
      "Para las horas baratas, mira en la app de tu comercializadora.";
  @override
  String get uurKiesZelf =>
      "Elegir yo mis horas baratas";
  @override
  String get salderenGestoptTitel =>
      "El balance neto ha terminado";
  @override
  String get salderenGestoptTekst =>
      "La electricidad solar que usas en casa vale ahora más que la que viertes. Introduce lo que te pagan ahora por la electricidad que viertes y tus costes de vertido, y el importe será correcto.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Días de tu prueba en los que la app tenía un plan para ti: $dagen. Aún no has marcado ningún ciclo. Por eso no se ha contado ningún ahorro.";
  @override
  String get nooitVanzelf =>
      "No tienes que hacer nada. Nunca se te cobra nada automáticamente.";
  @override
  String get koopGratisDal =>
      "Sigue gratis: las horas baratas de hoy.";
  @override
  String koopVia(String winkel) =>
      "Pagas una sola vez, a través de $winkel. Sin renovaciones automáticas.";
  @override
  String get proefWinkelWeg =>
      "El App Store no responde ahora. Por eso la prueba aún no puede empezar. Comprueba que tienes internet y que has iniciado sesión en el App Store.";
  @override
  String get herstelNogNiets =>
      "Aún no se ha encontrado ninguna compra. Inténtalo de nuevo en un minuto. Comprueba también que has iniciado sesión con la cuenta con la que compraste.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "¿Qué aparatos, y cómo se programan?";
  @override
  String get toonMijnPlan =>
      "Mostrar mi plan";
  @override
  String get timerKlaarOverUitleg =>
      "Eliges dentro de cuántas horas termina el programa.";
  @override
  String get timerStartOverUitleg =>
      "Eliges dentro de cuántas horas empieza el programa (inicio diferido).";
  @override
  String get timerEindtijdUitleg =>
      "Eliges la hora a la que termina el programa.";
  @override
  String get timerGeenUitleg =>
      "Enciendes la máquina tú. La app te dice a qué hora.";
  @override
  String get timerHulpKnop =>
      "¿Cómo lo veo en mi máquina?";
  @override
  String get timerHulpTitel =>
      "¿Cómo programo la máquina?";
  @override
  List<String> get timerHulpStappen => [
        "Llena la máquina y elige el programa.",
        "Pulsa el botón del reloj pequeño hasta que el número coincida con lo que dice la app.",
        "Pulsa el botón de inicio. La máquina espera y empieza sola. Después toca «$timerGezet» en la app.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Cómo reconocerlo: no puedes elegir menos tiempo del que dura el programa. Si eliges 3 horas, termina dentro de 3 horas.";
  @override
  String get timerHerkenStartOver =>
      "Cómo reconocerlo: ¿puedes elegir menos tiempo del que dura el programa, por ejemplo 1 hora? Entonces es este tipo. Si eliges 3 horas, empieza dentro de 3 horas.";
  @override
  String get timerHulpMerk =>
      "Cada marca lo llama de una forma: inicio diferido, hora de fin, «Fin en». ¿Dudas? Mira el manual de tu máquina.";
  @override
  String get zoLaten =>
      "Dejar así";
  @override
  String get geenMeldingen =>
      "No, sin avisos";
  @override
  String get meldingenLaterAan =>
      "Siempre puedes activarlos en $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "¿Quieres un aviso de esto por la mañana?";
  @override
  String get plaatsTypHint =>
      "Escribe las primeras letras";
  @override
  String get plaatsNietGevonden =>
      "¿Tu pueblo no está en la lista? Elige la localidad más grande que quede más cerca. Es suficiente.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: esta noche no hay que hacer nada. Prográmalo mañana por la mañana.';
  @override
  String get testMeldingKnop => 'Enviar una notificación de prueba';
  @override
  String testMeldingTitel(String titel) => 'Ejemplo: $titel';
  @override
  String get testMeldingUitleg =>
      'Esto es una prueba: así es tu notificación de la mañana.';
  @override
  String get testMeldingGestuurd =>
      'Notificación de prueba enviada. ¿No la ves? Mira en «$hulpMelding».';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'No se pudo enviar la notificación de prueba.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "En casa y fuera";
  @override
  String get stilleUrenTitel =>
      "No planificar mientras duermes";
  @override
  String stilleUrenTijden(String from, String to) =>
      "De $from a $to.";
  @override
  String get thuisKortIemand =>
      "Alguien en casa de día";
  @override
  String get thuisKortWeg =>
      "Nadie en casa de día";
  @override
  String thuisKortVanaf(String tijd) =>
      "En casa desde ${_las(tijd)}";
  @override
  String get thuisKortPerDag =>
      "Distinto según el día";
  @override
  String get stilleUrenAanKort =>
      "no mientras duermes";
  @override
  String wegKort(String datum) =>
      "fuera hasta el $datum incluido";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · vertido $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · vertido $back · costes $cost";
  @override
  String warmtepompKort(String kw) =>
      "Bomba de calor: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "En Dinamarca la app suma ella misma la tarifa de red de tu distribuidora para cada hora. No la pongas aquí.";
  @override
  String get allInNettariefKies =>
      "En Dinamarca la app suma la tarifa de red de tu distribuidora para cada hora. Elige primero tu distribuidora en $instellingen → $stroomEnPrijs. Hasta entonces no verás importes.";
  @override
  String get meldingOplossen =>
      "Solucionar";
  @override
  String get batterijVooraf =>
      "Tu teléfono limita el uso de batería de esta app. Un aviso puede llegar tarde o no llegar. Pon el uso de batería de la app en «Sin restricciones».";
  @override
  String proefLaterStarten({required bool zon}) =>
      "También puedes empezar la prueba más tarde, cuando vuelva el sol.${zon ? ' Hasta entonces, el momento más soleado de hoy sigue siendo gratis.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "En tu prueba de $dagen días aún no se ha contado ningún ciclo ni consejo: hubo poco sol.";
  @override
  String proefNietsGeteld(int dagen) =>
      "En tu prueba de $dagen días aún no se ha contado ningún ciclo ni consejo.";
  @override
  String get thuisWisselt =>
      "Depende del día";
  @override
  String get thuisWisseltDagen =>
      "Toca los días en que hay alguien en casa durante el día.";
  @override
  String get thuisWisseltMeer =>
      "Una hora propia para cada día la eliges en $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "¿Mejor no de noche?";
  @override
  String get nieuwTijden =>
      "La app elige ahora tus horas de inicio con más precisión. Por eso pueden ser distintas de las habituales.";
  @override
  String get nieuwOverdagWeg =>
      "¿No hay nadie en casa durante el día? La app te dice ahora qué conviene hacer antes de salir y qué al llegar a casa.";
  @override
  String get nieuwAutoZon =>
      "Tu coche recibe ahora más a menudo una hora de carga con tu propio sol.";
  @override
  String get nieuwLangApparaat =>
      "Una bomba de piscina, u otro aparato que funciona durante horas, recibe ahora las horas más soleadas.";
  @override
  String get nieuwTimerStap =>
      "¿Tu temporizador va en pasos de 2 o 3 horas? Ahora puedes indicarlo en tus aparatos. Así el consejo encaja con tu temporizador.";
  @override
  String get nieuwKoppelenZon =>
      "Nuevo: conecta tu contador, tu inversor o tu batería doméstica, normalmente en tu propio wifi. Así la app muestra lo que tus placas dan de verdad ahora y lo que sobra.";
  @override
  String get nieuwKoppelenAccu =>
      "Nuevo: conecta tu inversor o tu batería, normalmente en tu propio wifi. Así la app muestra lo llena que está de verdad tu batería ahora y lo que dan tus placas.";
  @override
  String get nieuwKoppelenMeter =>
      "Nuevo: conecta tu contador inteligente en tu propio wifi. Así la app muestra lo que tu casa toma ahora de la red. Solo lectura, solo en casa.";
  @override
  String get nieuwGrafieken =>
      "Nuevo en «$meerKnop»: $grafiekTitel. Ahí ves lo que han medido tus aparatos conectados, también por día.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Nuevo en «$meerKnop»: $grafiekTitel. Ahí ves los precios de la luz de hoy y los de mañana en cuanto se conocen.";
  @override
  String get nieuwHuisgenoten =>
      "El hogar se conecta ahora con una invitación que vale 10 minutos. Un teléfono que ya está conectado aprueba el nuevo. Después se comparten también los aparatos conectados y lo que miden.";
  @override
  String get nieuwSleutels =>
      "Nuevo: las claves de tus aparatos pueden ir en tu copia de seguridad, cifradas con una frase de contraseña que solo tú conoces. Así no tienes que volver a conectar tus aparatos en un teléfono nuevo.";
  @override
  String get nieuwJapan =>
      "Nuevo en Japón: la app conoce ahora los precios de la luz de JEPX para tu zona. ¿Tu precio cambia cada hora? Entonces elige «$contractUur».";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "¿Qué tamaño tiene tu batería doméstica?";
  @override
  String get accuWeetNiet =>
      "No lo sé";
  @override
  String get accuZonderGrootte =>
      "Sin el tamaño, la app no estima la noche. El tamaño está en la app o el manual de tu batería.";
  @override
  String get accuHint =>
      "Indica el tamaño y la app estimará la noche.";
  @override
  String get accuBruikbaar =>
      "Parte utilizable";
  @override
  String get accuRendement => "Eficiencia de carga y descarga (de la ficha técnica)";
  @override
  String get accuVermogen =>
      "Carga y descarga, hasta";
  @override
  String accuStandaard(String v) =>
      "¿No lo sabes? Déjalo así: la app cuenta entonces con $v.";
  @override
  String get accuStandVraag =>
      "¿Cuánta carga tiene ahora?";
  @override
  String accuStand(int pct, String tijd) =>
      "Nivel: ${percent(pct)} (a ${_las(tijd)}). La app cuenta desde ahí.";
  @override
  String get accuUitlegTitel =>
      "Así estima la app tu batería";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "La app calcula por media hora.\n\nTu batería solo se carga con el sol que tu casa y los aparatos planificados no usan, y no más rápido de lo que indicas. Sin sol da electricidad a tu casa: por la noche $avondKw\u00A0kW, de madrugada $nachtKw\u00A0kW (elegido por la app). De lo que entra, vuelve a salir alrededor del ${percent(rt)}. Esa cifra es de un fabricante (Tesla Powerwall 3, ficha técnica 2023); tu batería puede ser distinta. Si la app no sabe cuánta carga tiene, usa la estimación de ayer o, si no la hay, supone que está vacía a medianoche. Todo es una estimación.";
  @override
  String accuTot(String tijd) =>
      "Alcanza hasta ${_las(tijd)} aproximadamente.";
  @override
  String get accuTotOchtend =>
      "Alcanza hasta la mañana.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: esta noche con tu batería, desde ${_las(tijd)}";
  @override
  String accuAuto(String kwh) =>
      "Estimación: unos $kwh\u00A0kWh de tu batería. Lo que toma el coche ya no lo tiene tu casa por la noche.";
  @override
  String accuWhyStartStand(String kwh) =>
      "A medianoche tenía unos $kwh\u00A0kWh: según el nivel que indicaste.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "A medianoche tenía unos $kwh\u00A0kWh: la estimación de ayer.";
  @override
  String get accuWhyStartLeeg =>
      "No sabemos cuánta carga tenía: suponemos que estaba vacía a medianoche.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Tu batería: $kwh\u00A0kWh, ${percent(pct)} utilizable, carga y descarga hasta $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Hoy el sol la carga con unos $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Después del sol, tu casa usa unos $kwh\u00A0kWh (nevera, luz).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: unos $kwh\u00A0kWh de tu batería.";
  @override
  String accuOverzicht(String kwh) =>
      "De tu batería para tus aparatos: unos $kwh\u00A0kWh de sol propio (estimación).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Hoy queda fuera de tu plan y de tus avisos.';
  @override
  String get alGedaanUitleg =>
      'No cuenta como ahorro.';
  @override
  String get alGedaan =>
      'Ya hecho';
  @override
  String get alGedaanNietGeteld =>
      'Ya hecho. No cuenta como ahorro.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: hoy no cabe. Has pedido no planificar nada entre ${_las(van)} y ${_las(tot)}.'
          : '$naam: mañana no cabe. Has pedido no planificar nada entre ${_las(van)} y ${_las(tot)}.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: hoy no hay nadie en casa para encender el electrodoméstico.'
          : '$naam: mañana no hay nadie en casa para encender el electrodoméstico.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: hoy no cabe en las horas baratas durante el día. Tú eliges cuándo."
          : "$naam: mañana no cabe en las horas baratas durante el día. Tú eliges cuándo.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: hoy no hay ningún momento fuera de las horas caras.'
          : '$naam: mañana no hay ningún momento fuera de las horas caras.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Con 3 fases hoy sobra muy poco sol: hacen falta al menos $kw.'
          : 'Con 3 fases mañana sobra muy poco sol: hacen falta al menos $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Con 1 fase se puede de $van a $tot, si tu cargador o tu coche lo permite.';
  @override
  String widgetKlaar(String tijd) =>
      'termina $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: eso puede ahorrar. Lo que te ahorra a ti lo verás en «$overzichtTitel» tras unas semanas.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Tu prueba ha empezado';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'La app ya puede ayudarte de verdad. Por eso tu prueba gratuita de $dagen días empieza hoy. ¿Solo querías echar un vistazo? Si vuelves a tus ajustes anteriores ($pad) en un plazo de ${_plural(proberen, one: '$proberen día', other: '$proberen días')}, esta prueba no cuenta. Solo se puede hacer una vez.';
  @override
  String avondNachtStil(String van, String tot) =>
      '«$stilleUrenTitel» está activado ($van\u2060–\u2060$tot). Por eso este aviso no llega: la app no planifica nada de noche.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '«$stilleUrenTitel» está activado ($van\u2060–\u2060$tot). Este aviso solo llega para una noche barata fuera de esas horas.';
  @override
  String get stilleUrenAuto => 'No vale para el coche: carga sin ruido.';
  @override
  String get autoBoilerWarmtepompTitel => 'Coche, agua caliente y bomba de calor';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Hoy tu bomba de calor se queda con el sol (${approx('$kw\u00A0kW')}). Queda muy poco para tus aparatos.'
          : 'Mañana tu bomba de calor se queda con el sol (${approx('$kw\u00A0kW')}). Queda muy poco para tus aparatos.')
      : 'Tu bomba de calor usa ${approx('$kw\u00A0kW')} del sol durante el día. Las horas lo tienen en cuenta.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "No actualizado: ahora se usa otra vivienda.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Esta conexión es de «$naam». La app solo comparte ciclos y ajustes mientras se usa esa vivienda.";
  @override
  String get huisAlleenZon =>
      "Solo cuentan los ciclos con sol. Tu hogar también ve «Ya hecho», solo hoy. «Hoy no» es solo tuyo. También ven a qué hora pusiste un aparato.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Usar los ajustes del teléfono $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Usar los ajustes del teléfono: $name";
  @override
  String get huisgenootVeranderd =>
      "Alguien de tu hogar cambió algo. ¿Usarlo?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Configurado distinto en este teléfono: $wat. Si lo usas, esto también se cambia.';
  @override
  String get huisgenootBekijken =>
      "Ver";
  @override
  String get pauzeSamenTitel =>
      "Pausa";
  @override
  String get pauzeSamenUitleg =>
      "Sin notificaciones por un tiempo. ¿Estás fuera? Entonces tampoco plan ni widget. La última noche sí llega la notificación del día siguiente.";
  @override
  String get pauzeOokPlan =>
      "Tampoco plan ni widget (estoy fuera)";
  @override
  String get huisToevoegenNog =>
      "Añadir otra vivienda";
  @override
  String get jeGegevens =>
      "Teléfono nuevo";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Las reglas de cálculo son públicas';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Viviendas";
  @override
  String get huisToevoegen =>
      "Añadir una segunda vivienda";
  @override
  String get huisToevoegenUitleg =>
      "Por ejemplo, una casa de vacaciones. Cada vivienda tiene su propio lugar, placas, aparatos y registro.";
  @override
  String get huisToevoegenKnop =>
      "Añadir";
  @override
  String get huisNaamDit =>
      "Nombre de esta vivienda";
  @override
  String get huisNaamNieuw =>
      "Nombre de la nueva vivienda";
  @override
  String get huisNaamThuis =>
      "Casa";
  @override
  String get huisNaamVakantie =>
      "Casa de vacaciones";
  @override
  String get huisNieuwStart =>
      "La nueva vivienda empieza con los mismos ajustes, sin registro. Después elige en Ajustes ($grpPlaatsPanelen) su lugar y sus placas.";
  @override
  String huisWisselMislukt(String name) =>
      "No se ha podido cambiar. Sigues en $name. Inténtalo más tarde.";
  @override
  String huisWisselVraag(String name) =>
      "¿Cambiar a $name? La app se reinicia con los ajustes y el registro de esa vivienda.";
  @override
  String get huisWisselen =>
      "Cambiar";
  @override
  String get huisInGebruik =>
      "En uso";
  @override
  String get huisHernoemen =>
      "Cambiar nombre";
  @override
  String get huisVerwijderen =>
      "Quitar vivienda";
  @override
  String huisVerwijderVraag(String name) =>
      "¿Quitar $name? Se borrarán los ajustes y el registro de esa vivienda. No se puede deshacer.";
  @override
  String huisOpties(String naam) =>
      "Opciones de $naam";
  @override
  String get huisAppBreed =>
      "El idioma, las notificaciones y tu compra valen para todas las viviendas. El hogar compartido va con una sola vivienda. Un archivo para un teléfono nuevo contiene todas las viviendas.";
  @override
  String batterijAvond(String kwh) =>
      "Estimación: después del sol, tu batería da unos $kwh\u00A0kWh para la noche.";
  @override
  String get batterijWhyTitel =>
      "Cómo estimamos tu batería";
  @override
  String get batterijWhyRendement =>
      "Del sol que entra, vuelve a salir aproximadamente el 89\u00A0%: una parte se pierde al cargar y otra al descargar. Esa cifra es de un fabricante (Tesla Powerwall 3, ficha técnica de 2023). Tu batería puede ser distinta.";
  @override
  String get batterijWhyOnzeker =>
      "Es una estimación: el sol, tu consumo real y el nivel de tu batería pueden variar.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Bomba de piscina";
  @override
  String get ogGeneratorKnop =>
      "Generador";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Pongo el generador en marcha durante $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "¿Cuánto tiempo?";
  @override
  String get ogGeneratorKw =>
      "¿Cuántos kW entran en la batería?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Cuenta ese día como +$kwh\u00A0kWh, en el momento en que la batería está más vacía. Son tus propias cifras.";
  @override
  String ogGenerator(String kwh) =>
      "Generador: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "En %";
  @override
  String get ogInVolt =>
      "En voltios";
  @override
  String get ogVoltUitleg =>
      "Mide la tensión cuando la batería lleve 6 horas sin cargar ni dar corriente. Por ejemplo, temprano por la mañana, antes de que el sol llegue a las placas, con todo lo posible apagado. Con consumo, la batería parece más vacía de lo que está. La tabla es de Trojan, para baterías de plomo-ácido abiertas a 25\u00A0°C. Para AGM o gel es una estimación.";
  @override
  String get inAgenda =>
      "Añadir al calendario";
  @override
  String agendaTitel(String apparaat) =>
      "Encender: $apparaat";
  @override
  String get agendaMislukt =>
      "No se ha encontrado ningún calendario en este teléfono.";
  @override
  String get csvKnop =>
      "Registro como hoja de cálculo (CSV)";
  @override
  String get fooiUitleg =>
      "Una propina ayuda a pagar los servidores del tiempo, de los precios de la luz y de compartir con quienes viven contigo, y los costes del propio desarrollo, como GitHub. Así SunMoment sigue sin anuncios ni cuentas, y gratis para quien no puede pagar. La propina es voluntaria: no recibes nada extra a cambio.";
  @override
  String fooiKnop(String prijs) =>
      "Propina de $prijs";
  @override
  String get fooiDank =>
      "Gracias por tu propina.";
  @override
  String get fooiMinder =>
      "Una menos";
  @override
  String get fooiMeer =>
      "Una más";
  @override
  String get fooiAantal =>
      "Número de propinas";
  @override
  String get fooiAantalInPlay =>
      "¿Más de una? Elige el número en la pantalla de pago de Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Tu propio precio por kWh";
  @override
  String get allInUitleg =>
      "Con precios por hora pagas más que el precio de mercado. Escribe lo que se suma por kWh, tal como aparece en tu factura o tu contrato: impuestos y peajes, y el margen de tu comercializadora, ambos sin IVA. Así ves lo que cuesta cada ciclo, en céntimos. Sin estos números solo ves barato y caro. Vacía los campos para borrar tu precio.";
  @override
  String get allInBelasting =>
      "Impuestos y peajes por kWh (sin IVA)";
  @override
  String get allInOpslag =>
      "Margen de tu comercializadora por kWh (sin IVA)";
  @override
  String get allInBtw =>
      "IVA";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Ejemplo: con un precio de mercado de $beurs por kWh pagas $prijs por kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag con tu precio";
  @override
  String get vergelijkFormule =>
      "Calcular la media con tu propio precio";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Media de las $uren horas que conoce la app; cada hora cuenta igual. Tu factura anual es más exacta: cuenta cuándo usaste realmente la electricidad.";
  @override
  String get voorproefTitel =>
      "Excedentes por año";
  @override
  String get voorproefVeld =>
      "kWh vertidos a la red el año pasado (de tu factura anual)";
  @override
  String voorproefTekst(String kwh) =>
      "Viertes ${approxKwh(kwh)} a la red al año.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Con ${_plural(n, one: '$n ciclo', other: '$n ciclos')} por semana con tu sol, viertes a la red ${approxKwh(kwh)} menos al año. Es una estimación.";
  @override
  String get voorproefStaffels =>
      "Algunas comercializadoras cobran costes por verter en tramos: por encima de cierta cantidad de kWh pagas un importe más alto. Tu propia comercializadora te puede decir cómo funciona en tu caso.";
  @override
  String balkonTitel(int watt) =>
      "¿Qué darían $watt W en mi balcón?";
  @override
  String get balkonUitleg =>
      "Solo una prueba: tus ajustes no cambian. La app calcula con placas solares normales de 430\u00A0Wp cada una. Elige abajo la potencia de tu kit.";
  @override
  String get balkonRechtop =>
      "Vertical (en la barandilla del balcón)";
  @override
  String get balkonSchuin =>
      "Inclinado (en el suelo o en un tejado plano)";
  @override
  String balkonJaar(String kwh) =>
      "En un año normal, ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Hoy, con el tiempo actual: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Esto es lo que producen las placas. Solo ahorras en lo que tu casa usa en ese momento; el resto suele ir a la red sin compensación.";
  @override
  String get balkonNietOpgeslagen =>
      "Es una estimación en kWh. No se ha guardado nada. La app calcula con un balcón sin sombra. Si le da la sombra, será menos.";
  @override
  String get stroomkaartTitel =>
      "Precio por hora";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Precio por hora. Barato: $goedkoop. Caro: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Con tu precio: de ${approx(laag)} a ${approx(hoog)} por kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "En casa, día a día";
  @override
  String get weekroosterUitleg =>
      "Por ejemplo, en casa el lunes y en el trabajo el miércoles. La secadora y los aparatos sin temporizador esperan entonces a que haya alguien en casa.";
  @override
  String get weekroosterThuis =>
      "En casa";
  @override
  String get weekroosterWegWisselt =>
      "Fuera, la hora varía";
  @override
  String weekroosterWegTot(String tijd) =>
      "Fuera, en casa desde ${_las(tijd)}";
  @override
  String get weekroosterGelijk =>
      "Igual todos los días";
  @override
  String get huisInstellingenOvernemen =>
      "Usar los ajustes de tu hogar";
  @override
  String get huisInstellingenVraag =>
      "¿Usar los ajustes de tu hogar?";
  @override
  String get huisInstellingenUitleg =>
      "Tu lugar, tejado, aparatos, temporizadores, contrato y precios, distribuidora y coche pasan a ser los del otro teléfono. Tus notificaciones, tu idioma, «$grpThuisWeg», tu compra y la conexión siguen siendo tuyos.";
  @override
  String get huisInstellingenKnop =>
      "Usar";
  @override
  String get huisInstellingenKlaar =>
      "Ajustes copiados";
  @override
  String get huisInstellingenFout =>
      "No ha funcionado. Inténtalo más tarde.";
  @override
  String get huisInstellingenDelen =>
      "Tu hogar también recibe tu lugar, tejado, aparatos, temporizadores, contrato, precios y coche, cifrados, para poder copiarlos. Eso nunca pasa solo. También ven el nombre de este teléfono.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Compartir mis ajustes con las personas de casa";
  @override
  String wegVanTot(String van, String tot) =>
      "Fuera del $van al $tot, ambos incluidos";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Estás fuera hasta el $tot incluido. Hasta entonces, sin plan ni notificaciones.${offGrid ? " La app solo sigue la batería." : ""}";
  @override
  String get wegTerug =>
      "Ya he vuelto";
  @override
  String get wegWidget =>
      "Estás fuera";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Mañana estás fuera";
  @override
  String get dakPlatLiggend =>
      'Plano en horizontal (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      '¿Tejado plano con placas al este y al oeste? Usa dos partes';
  @override
  String get warmtepompVraag =>
      'Bomba de calor para calefacción';
  @override
  String warmtepompKw(String kw) =>
      'De día en invierno: ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Una estimación. En invierno, una bomba de calor también gasta electricidad de día. Esa electricidad va primero a la bomba de calor, así que queda menos sol para tus aparatos. Los días más templados la app cuenta menos, los días cálidos nada. Quizá la app de tu bomba de calor muestre cuánto gasta de día. No cuentes aquí el agua caliente. Eso lo pregunta la app en el termo.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Luz barata esta noche: $venster';
  @override
  String get avondmeldingNacht =>
      'Notificación de la noche: noche barata';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Qué envía la app";
  @override
  String get privacyKopWeer =>
      "Tiempo";
  @override
  String get privacyKopHuisgenoten =>
      "Hogar";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Sin cuenta. La app no nos envía nada que podamos leer.",
        "Solo recibimos los mensajes que tú nos envíes.",
        "Todos tus ajustes se quedan en tu teléfono, salvo si conectas tu hogar. Con una tarifa dinámica, tu teléfono también descarga de Bunny.net el archivo de precios de tu zona de precios.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Tu teléfono pide él mismo la previsión (datos de servicios meteorológicos como el alemán DWD). Como en cualquier petición por internet, la fuente del tiempo ve tu dirección IP.",
        "Tu previsión está hecha para tu propio sitio. Tu teléfono descarga una región grande de nuestros archivos meteorológicos en Bunny.net y elige él mismo tu sitio. Así nadie sabe dónde vives. Como en cualquier petición por internet, Bunny.net ve tu dirección IP, pero no tu sitio ni tus ajustes.",
        "Bright Sky es solo una reserva: si nuestros propios archivos meteorológicos fallan, un teléfono Android pide el tiempo a Bright Sky. Bright Sky recibe entonces tu ubicación, redondeada a una zona de unos 10\u00A0km. No en iPhone ni iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Solo si conectas tu hogar.",
        "Entonces tu lista de qué aparato pusiste y cuándo, y los ajustes de tu casa (localidad, tejado, aparatos, contrato), pasan cifrados por nuestro pequeño script en Bunny.net. También va qué aparato marcaste hoy como «Ya hecho». Eso nunca cuenta como ahorro.",
        "Nosotros no podemos leerlos. Alguien de tu hogar solo adopta tus ajustes con un botón, nunca por sí solo.",
      ];
  @override
  String get privacyAllesLezen =>
      "Leer todo";
  @override
  String get beloftesKop =>
      "Promesas que puedes comprobar";
  @override
  String get belofteAccount =>
      "Sin cuenta";
  @override
  String get belofteAccountCheck =>
      "No creas ninguna cuenta con nosotros ni inicias sesión con nosotros.";
  @override
  String get belofteTracking =>
      "Sin rastreo";
  @override
  String belofteTrackingCheck(String online) =>
      "En «$online» ves las últimas peticiones de la app y adónde fueron.";
  @override
  String get belofteData =>
      "Tus datos son tuyos";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: todos tus datos en un solo archivo.";
  @override
  String get belofteSom =>
      "Cada ahorro tiene su cálculo";
  @override
  String get belofteSomCheck =>
      "Toca la (i) junto a un ahorro.";
  @override
  String get belofteOnafhankelijk =>
      "Independiente";
  @override
  String get belofteOnafhankelijkCheck =>
      "Sin acuerdos con compañías de energía. Sin anuncios, sin suscripción.";
  @override
  String get helpVerbeterenTitel =>
      "Ayuda a mejorar SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Envía unos pocos números que puedes revisar antes";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment no tiene software de rastreo. ¿Quieres ayudar? Envía estos números. Los ves abajo exactamente como irán en el correo. Nada se envía solo: el correo lo envías tú, y antes puedes borrar lo que quieras.";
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
      "Todo es gratis para ti";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "No tienes placas solares y pagas el mismo precio todo el día. Entonces no hay nada que bloquear: todo en la app sigue siendo gratis. Si añades placas, horas baratas o precios por hora, podrás empezar aquí la prueba gratuita de $dagen días cuando quieras."
      : "No tienes placas solares y pagas el mismo precio todo el día. Entonces no hay nada que bloquear: todo en la app sigue siendo gratis. Si añades placas, horas baratas o precios por hora, empezará entonces la prueba gratuita de $dagen días.";
  @override
  String get koopMens =>
      "Tu compra paga las previsiones del tiempo y mantiene la app sin anuncios y sin cuenta de SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "Pagas el mismo precio todo el día. ¿Te ahorraría dinero un contrato con horas baratas? Introduce los precios de una oferta que hayas encontrado tú.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Tu precio ahora: $prijs por kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Precio en las horas baratas, todo incluido";
  @override
  String get vergelijkDuur =>
      "Precio en las horas caras, todo incluido";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Primero introduce tu propio precio por kWh. Así la app podrá comparar.";
  @override
  String get vergelijkEenAltijd =>
      "Con estos precios, tu propio precio siempre es más barato.";
  @override
  String get vergelijkUrenAltijd =>
      "Con estos precios, un contrato con horas baratas siempre sale más barato. Incluso su precio en las horas caras es más bajo que tu propio precio.";
  @override
  String vergelijkDrempel(int procent) =>
      "Las horas baratas solo ahorran dinero si usas más del ${percent(procent)} de tu electricidad en las horas baratas.";
  @override
  String get vergelijkUurUitleg =>
      "Tienes un contrato con precios por hora. Compara lo que pagaste de media con un precio fijo.";
  @override
  String get vergelijkGemiddeld =>
      "Pagado de media por kWh, todo incluido (de tu factura)";
  @override
  String get vergelijkVast =>
      "Precio fijo para comparar, todo incluido";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Con precios por hora pagaste unos $verschil menos por kWh que con este precio fijo.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Este precio fijo es unos $verschil por kWh más bajo que lo que pagaste con precios por hora.";
  @override
  String get vergelijkGelijk =>
      "Con estos precios cuesta más o menos lo mismo.";
  @override
  String get vergelijkZonderPrijzen =>
      "Rellena los dos precios de arriba y la app los compara.";
  @override
  String get vergelijkGrens =>
      "Aquí solo cuenta el precio por kWh. Las cuotas fijas mensuales y los descuentos no se incluyen; compáralos tú. La app no nombra comercializadoras.";
  @override
  String get prijzenVeranderdTitel =>
      "¿Han cambiado tus precios?";
  @override
  String get prijzenVeranderdTekst =>
      "Los precios pueden cambiar, por ejemplo con un año nuevo o un contrato nuevo. Mira tu última factura. Con los precios correctos, los importes de la app son correctos.";
  @override
  String get prijzenNakijken =>
      "Revisar precios";
  @override
  String get prijzenKloppen =>
      "Siguen bien";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Normas e importes de tu país revisados por última vez el ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Luz y precio';
  @override
  String get zonnepanelenGeen =>
      'Placas solares: ninguna';
  @override
  String get geenAuto =>
      'Sin coche';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Coche: $phases fase, $amps\u00A0A', other: 'Coche: $phases fases, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 coches';
  @override
  String get kwhPerBeurtVraag =>
      '¿Cuánta electricidad gasta un ciclo?';
  @override
  String kwhStandaard(String v) =>
      '¿No lo sabes? Déjalo en $v.';
  @override
  String get drogerSoortVraag =>
      '¿Qué tipo de secadora tienes?';
  @override
  String get drogerCondens =>
      'Secadora de condensación o de evacuación';
  @override
  String get drogerWarmtepomp =>
      'Secadora con bomba de calor';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Una secadora con bomba de calor gasta mucha menos electricidad. Contamos con unos $kwh por ciclo. Es una estimación: si sabes el dato exacto, cámbialo abajo.';
  @override
  String get stilleUrenUitleg =>
      'La app no planifica ningún ciclo en estas horas, aunque la luz sea entonces más barata. Útil si tienes vecinos.';
  @override
  String get stilleUrenVan =>
      'Desde';
  @override
  String get wakkerUrenTitel =>
      '¿A qué horas no duermes?';
  @override
  String get stilleUren2Titel =>
      'También un descanso durante el día';
  @override
  String get stilleUrenTot =>
      'Hasta';
  @override
  String get resetTitel =>
      'Se ha restablecido un ajuste';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Al arrancar, la app no pudo leer un ajuste. Ha vuelto a su valor inicial. Comprueba en Ajustes que todo está bien.' : 'Al arrancar, la app no pudo leer un ajuste en «$groep». Ha vuelto a su valor inicial. Comprueba ahí, en Ajustes, que todo está bien.';
  // r4-c
  @override
  String get crashKaartTitel => 'Algo salió mal';
  @override
  String get crashKaartTekst =>
      '¿Quieres enviar un informe? Primero ves lo que contiene. No se envía nada por sí solo.';
  @override
  String get crashKaartKnop => 'Ver el informe';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Hoy no';
  @override
  String get vandaagNietAlle => 'Todos: hoy no';
  @override
  String get alGedaanNietOpZon => 'Ya hecho (sin sol)';
  @override
  String get alGedaanTeltNiet => 'Ya hecho, sin sol. No cuenta como ahorro.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: hoy no o ya hecho';
  @override
  String drogerMorgen(String tijd) => 'Mañana a ${_las(tijd)} la secadora sí cabe con sol.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'En invierno: el domingo por la tarde, el mejor día de colada de la semana, si lo hay. Y en un día soleado, una notificación por la mañana.';
  @override
  String get meldingAvondSub =>
      'La tarde antes de un día soleado: qué dejar preparado para mañana.';
  @override
  String meldingGemist(int n) =>
      'La notificación de la mañana no llegó ${_plural(n, one: 'una vez', other: '$n veces')} en los últimos días. A menudo el teléfono detiene la app para ahorrar batería.';
  @override
  String get balkUitlegKnop => '¿Qué significan las barras?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Sol y temperatura';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Hoy, más sol entre ${_las(from)} y ${_las(to)}.'
          : 'Mañana, más sol entre ${_las(from)} y ${_las(to)}.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Hoy, poco sol.' : 'Mañana, poco sol.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Hasta $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'hasta $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      '¿Tiendes la ropa fuera? El sol y el calor ayudan. La app no sabe si va a llover.';
  @override
  String somInJaar(int jaar, String som) => 'En $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Tus datos en un solo archivo';
  @override
  String get verhuisUitleg =>
      'Guarda tus ajustes y tu registro en un solo archivo. Envíatelo, por ejemplo por correo o a tu nube. Después ábrelo aquí en tu teléfono nuevo. El archivo es también una copia de tus datos que puedes leer.\n\nEl archivo contiene tu localidad: no lo compartas con nadie más. La clave de tu hogar no está en él: vuelve a conectar el teléfono nuevo. Recuperas tu compra con «$herstelKnop» en $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Crear y compartir archivo';
  @override
  String get verhuisOpenen =>
      'Abrir archivo';
  @override
  String get verhuisVervangVraag =>
      '¿Pasar los datos?';
  @override
  String get verhuisOverzetten =>
      'Pasar';
  @override
  String get verhuisKlaar =>
      'Listo: tus datos ya están en este teléfono.';
  @override
  String get verhuisFoutGeenBestand =>
      'Este no es un archivo de SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Este archivo viene de una versión más nueva de SunMoment. Actualiza primero la app.';
  @override
  String get verhuisFoutKapot =>
      'Este archivo está dañado. Elige otro archivo de SunMoment, como una copia de seguridad más antigua, o crea un archivo nuevo.';
  @override
  String get verhuisGeenDeelscherm =>
      'Compartir no funciona en este teléfono.';
  @override
  String get verhuisHuizenOntbreken =>
      "Atención: solo la vivienda en uso está en este archivo.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: mis datos';
  @override
  String get verhuisNotitie =>
      'Tus ajustes y tu registro de SunMoment. Abre SunMoment en tu teléfono nuevo y toca «$alElders → $verhuisStart» en la primera pantalla. O más tarde: $instellingen → $grpApp → $jeGegevens. Contiene tu localidad: no lo compartas con nadie más.';
  @override
  String get verhuisStart =>
      '¿Teléfono nuevo o una copia de seguridad? Recupera tus datos';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? '¿Sombra en tu placa del balcón?'
      : '¿Sombra en tu tejado?';
  @override
  String get schaduwUitleg =>
      '¿Hay un árbol o una casa delante del sol? Elige hasta qué hora o desde qué hora tus placas están a la sombra. En esas horas la app solo cuenta la luz del cielo, no el sol directo. La sombra cambia con las estaciones, así que es una estimación.';
  @override
  String get schaduwTot =>
      'Sombra hasta aprox.';
  @override
  String get schaduwVanaf =>
      'Sombra desde aprox.';
  @override
  String get schaduwGeen =>
      'Ninguna';
  @override
  String ampSpoken(int amps) => '$amps amperios';
  @override
  String kwhSpoken(int kwh) => '$kwh ${_plural(kwh, one: 'kilovatio hora', other: 'kilovatios hora')}';
  @override
  String get autoKlaarVraag =>
      '¿A qué hora tiene que estar cargado el coche?';
  @override
  String get autoKwhVraag =>
      '¿Cuánto cargas normalmente?';
  @override
  String get autoKwhUitleg =>
      'Aproximadamente cuántos kWh añade a la batería una carga habitual. Muchos coches y cargadores lo muestran al terminar de cargar. Si no lo sabes, la app indica todo el tramo barato.';
  @override
  String get autoKwhWeetNiet =>
      'No lo sé';
  @override
  String get autoKwhAnders =>
      "Otra cantidad";
  @override
  String get autoZelfZetten =>
      'La app no empieza a cargar por sí sola. Pon esta hora en la app de tu coche o en tu cargador.';
  @override
  String get autoTijdMaaktNietUit =>
      "Coche: los precios apenas cambian de una hora a otra. La hora (casi) no cambia tu factura.";
  @override
  String get autoPrijzenNogNiet =>
      "Coche: los precios por hora hasta la hora en que el coche debe estar cargado aún no están. Suelen llegar a lo largo de la tarde o de la noche.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Los ajustes y el registro de este teléfono se sustituirán por los del archivo.'
      : 'Los ajustes y el registro de este teléfono se sustituirán por los del archivo del ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Las personas de tu hogar lo notarán: se sustituyen los ciclos de este teléfono.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Solo se sustituye la vivienda $naam. Tus otras viviendas se quedan como están.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Las otras viviendas del archivo no se añaden: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Se añaden las otras viviendas del archivo: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Coche: carga de $from a $to. Es cuando la electricidad es más barata.'
          : 'Coche: carga de $from a $to ($kwh\u00A0kWh). Es cuando la electricidad es más barata.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Coche: hasta ${_las(to)} la electricidad es igual de barata a cualquier hora. Carga cuando te venga bien.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Coche: carga de $from a $to ($kwh\u00A0kWh). Las horas baratas por sí solas no bastan para eso.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Coche: hasta ${_las(to)} no hay tiempo suficiente para $kwh\u00A0kWh. Carga de $from a $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'En ese tiempo caben unos $fits\u00A0kWh. ¿Quieres más? En $waar, pon más tarde la hora a la que tiene que estar cargado el coche.';
  // top10-c
  @override
  String get feedbackZin =>
      'Esta frase está mal';
  @override
  String get feedbackZinUitleg =>
      '¿Hay alguna frase en la app que esté mal o suene rara? Cópiala abajo y escribe cómo quedaría mejor. También se envían tu idioma y los nombres de las últimas pantallas; los ves abajo.';
  @override
  String get feedbackZinSjabloon =>
      'La frase en la app:\n\nAsí queda mejor:\n';
  @override
  String get maandDelenTip =>
      'Compartir como imagen';
  @override
  String get deelPlaatjeUitleg =>
      'Esta es la imagen que compartes. No muestra ningún nombre ni localidad.';
  @override
  String get deelOpPlay =>
      'SunMoment · en Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · en el App Store';
  @override
  String get weerdataKortZonder =>
      'Tiempo: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Desde el ${weekdagLang(weekday)} tu batería irá justa.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Desde el ${weekdagLang(weekday)} tu batería irá justa. Mejor lava el ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Un kWh cuesta entonces $at; en un momento normal, $normal. No es más barato, así que la app no cuenta ningún ahorro aquí.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Invierno: poco sol';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Tu kit solar de balcón recibe poco sol hasta más o menos ${maandNaam(maand)}. En un día soleado sigues viendo aquí el mejor momento.'
      : 'Tus placas reciben poco sol hasta más o menos ${maandNaam(maand)}. En un día soleado sigues viendo aquí el mejor momento.';
  @override
  String netTip(String van, String tot) =>
      "Mejor para la red: entre ${_las(van)} y ${_las(tot)}, usa la menor electricidad posible. La luz, la tele y el portátil no son problema.";
  @override
  String get netTipBron =>
      'Fuente: Gobierno de los Países Bajos (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Se abre en tu navegador';
  @override
  String get nieuwTitel =>
      'Novedades';
  @override
  String get nieuwTekst =>
      "Ahora puedes conectar tu contador, tu inversor o tu batería doméstica, normalmente en tu propio wifi. Así ves lo que de verdad pasa ahora, también en gráficos en «$meerKnop».";
  @override
  String get onlineTitel =>
      '¿Qué hizo la app en internet?';
  @override
  String get onlineUitleg =>
      'Las últimas 50 veces que la app descargó o envió algo por internet. Esta lista se queda en tu teléfono. ¿Pone «Error»? Es normal si no tuviste internet un rato. La app lo vuelve a intentar más tarde. Bunny.net y Bright Sky son los servidores donde la app descarga el tiempo y los precios. No están en esta lista: compras, propinas y valoraciones. Eso lo gestiona tu teléfono con Google Play o el App Store.';
  @override
  String get onlineLeeg =>
      'Nada todavía.';
  @override
  String get onlineWissen =>
      "Borrar la lista";
  @override
  String get onlineVaakGelezen =>
      "Lo que la app lee en internet cada minuto, como un aparato vía internet, aparece aquí solo las últimas 10 veces.";
  @override
  String get onlineWeerBestanden =>
      'Tiempo (archivos meteorológicos propios, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Tiempo (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Precios de la luz (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Tarifa de red (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Enviado: una zona grande alrededor de tu localidad (más o menos del tamaño de un país). No dónde vives.';
  @override
  String get onlineStuurtPlaats =>
      'Enviado: tu localidad, redondeada a unos 10\u00A0km, y la fecha';
  @override
  String get onlineStuurtZone =>
      'Enviado: tu zona de precios y la fecha';
  @override
  String get onlineStuurtNetbedrijf =>
      'Enviado: tu distribuidora';
  @override
  String get onlineStuurtNiets =>
      'Enviado: nada sobre ti';
  @override
  String get onlineStuurtHuis =>
      'Enviado: un código aleatorio de tu hogar y otro de este teléfono (no tu número de teléfono), y un número de control. El resto va cifrado.';
  @override
  String get onlineGelukt =>
      'Hecho';
  @override
  String get onlineNietNieuw =>
      'Hecho, nada nuevo';
  @override
  String get onlineMislukt =>
      'Error';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Costes de vertido por kWh';
  @override
  String get tariefKostenVraag =>
      '¿Cuánto pagas por cada kWh que viertes a la red? Si no pagas nada, déjalo vacío.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Es más que tu precio de la luz. ¿Querías decir $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Mientras tengas balance neto, cada kWh que usas tú te ahorra los costes de vertido: unos $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Mientras tengas balance neto, elegir la hora ahorra poco. ¿Pagas costes de vertido? Indícalos en «Tu precio de la luz».';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Con tu tarifa, cada kWh que usas tú ahorra ahora $now (costes de vertido) y, a partir de $fromYear, $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Con tu tarifa: comprar luz cuesta $prijs por kWh, verterla te da $terug y cuesta $kosten. Cada kWh que usas tú ahorra, pues, $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Mientras tengas balance neto, lo que viertes se descuenta de lo que consumes. Pero los costes de vertido se pagan por todo lo que viertes. Cada kWh que usas tú ahorra, pues, $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Costes de vertido: el importe que indicaste tú, de tu factura anual o lista de precios.';
  @override
  String get waarom =>
      '¿Por qué?';
  @override
  String get waaromMoment =>
      '¿Por qué este momento?';
  @override
  String waaromVan(String naam) =>
      '$naam: ¿por qué este momento?';
  @override
  String get zoRekenenWe =>
      'Así calculamos';
  @override
  String get bronnenKop =>
      'Fuentes';
  @override
  String get weerBronHint => 'Muestra la fuente del tiempo';
  @override
  String get alleBronnen =>
      'Todas las fuentes';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'En un momento normal (inicio entre ${_las(van)} y ${_las(tot)}) es ${approxKwh(kwh)} de media (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'La app compara horas de inicio de media en media hora y elige el inicio en que el sol cubre mejor los ciclos.';
  @override
  String get regelNaWas =>
      'La secadora no arranca hasta que la lavadora termina.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Ya no cabe en la parte más soleada del día. Después, el sol aún cubre ${approxPercent(pct)}; desde el ${percent(min)} la app lo planifica igualmente.';
  @override
  String get regelNaElkaar =>
      'Dos aparatos nunca calientan a la vez: el siguiente empieza cuando el anterior ha calentado.';
  @override
  String regelTimerPast(String uren) =>
      'Tu temporizador se puede programar como mucho con $uren de antelación; este momento entra en ese margen.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Tu temporizador se puede programar como mucho con $uren de antelación. Por eso lo programas a partir de ${_las(tijd)}.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Dijiste que de día hay alguien en casa.'
      : 'Dijiste que de día no hay nadie en casa. Entonces el temporizador inicia el ciclo, y la secadora solo funciona si hay alguien en casa.';
  @override
  String regelThuiskomst(String tijd) =>
      'Llegas a casa hacia ${_las(tijd)}: el ciclo acaba justo entonces.';
  @override
  String get regelOffGrid =>
      'Aislada de la red: la app solo planifica lo que tu batería y tu inversor pueden aguantar.';
  @override
  String waaromSchatting(String tijd) =>
      'Estimación con la previsión del tiempo de ${_las(tijd)}. Cuanto más lejos, menos segura.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'En el mejor momento tus placas solo dan ${approxKwh(kwh)} más de sol propio que en un momento normal. Por debajo de $grens\u00A0kWh la app no da una hora.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag un lavado puede recibir ${approxKwh(kwhDag)} de sol propio, ${isToday ? 'hoy' : 'mañana'} ${approxKwh(kwhNu)}. La app solo dice «deja la colada» si un día posterior da al menos $grens\u00A0kWh más.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Con tu tarifa: comprar luz cuesta $prijs por kWh, verterla te da $terug. Cada kWh que usas tú ahorra, pues, $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'No has introducido tu tarifa. La app usa la estimación de tu país: un kWh que usas tú ahorra $bereik. Tomamos el valor bajo: $laag.';
  @override
  String get bronSchatting =>
      'Estimación para tu país: investigación propia de SunMoment sobre precios de la luz y compensación por excedentes (octubre–noviembre 2026).';
  @override
  String get somNietGeteld =>
      'No se cuenta: el resto de tu consumo, ni lo que hace una batería doméstica.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Solo cuentan los ciclos marcados con «$aan» o «$timer».';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n ciclo: en total ${approxKwh(kwh)} más de sol propio.', other: '$n ciclos: en total ${approxKwh(kwh)} más de sol propio.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Momento normal ($van–$tot): de media $prijs por kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Tu costumbre ($uren): de media $prijs por kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam en el momento previsto: de media $prijs por kWh.';
  @override
  String get somPrijzenEigen =>
      'Precios: los que introdujiste.';
  @override
  String somPrijzenVast(String bron) =>
      'Precios: los precios fijos de estas horas ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Hoy" : "Mañana"} de $van a $tot el precio podría ser negativo. Es una estimación, así que no es seguro. Si algo tiene que funcionar de todos modos, ponlo entonces.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "El precio podría ser negativo ahora, hasta ${_las(tot)}. Es una estimación, así que no es seguro. Si algo tiene que funcionar de todos modos, ponlo ahora.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Entre ${_las(van)} y ${_las(tot)} el precio podría ser negativo: verter a la red podría costarte dinero. En esas horas, usa tú toda la electricidad que puedas.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Precio estimado durante el ciclo: de media $prijs por kWh, probablemente entre $lo y $hi. En un momento normal ($van–$tot) ese día: de media $gewoon. Una estimación, no el precio de mercado.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Precio de mercado durante el ciclo: de media $prijs por kWh. En un momento normal ($van–$tot) ese día: de media $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Con la tarifa de red de tu distribuidora, sin impuestos ni el margen de tu comercializadora.'
      : 'Sin impuestos, peajes ni el margen de tu comercializadora.';
  @override
  String regelWakker(String van, String tot) =>
      'Lo que enciendes a mano, y la secadora, la app solo lo planifica entre ${_las(van)} y ${_las(tot)}.';
  @override
  String get regelGoedkoopst =>
      'La app elige el momento más barato que aún es posible.';
  @override
  String get somGoedkoopBeurt =>
      'En cada ciclo miramos la diferencia de precio: el precio de comparación menos el precio en ese momento. Esa diferencia por los kWh del ciclo es tu ahorro. Contamos con tus propios precios del momento en que lo marcaste.';
  @override
  String get somTip =>
      'Por consejo: los kWh de la fuente × tu propio precio.';
  @override
  String somMetUren(String som) =>
      'Con tus horas baratas: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Con un solo precio: $som';
  @override
  String somOpZon(String som) =>
      'Con tu propio sol: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Horas baratas y consejos: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Sol: ${approxKwh(zon)}. Consumo básico: ${approxKwh(vast)}. Ciclos previstos: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Batería: ${approxKwh(begin)} al empezar el día, ${approxKwh(eind)} al final.';
  @override
  String ogSomKrap(String reserve) =>
      'Justo significa: la batería acaba el día por debajo de ${approxKwh(reserve)}, o se agota. La app se guarda esa cantidad como reserva.';
  @override
  String get taalLandWijzig => 'Cambiar';
  @override
  String get beveiligingMail =>
      '¿Un problema de seguridad? Escríbenos un correo.';
  @override
  String get meldingAanzetten => 'Activar';
  @override
  String get urenOntbreken =>
      'Elige qué horas son más baratas. Hasta entonces, la app cuenta con un solo precio.';
  @override
  String urenVerlopen(String naam) =>
      'La app no está segura de que tus horas ($naam) sigan siendo correctas. Actualiza la app o introduce tú tus horas baratas. Hasta entonces, la app cuenta con un solo precio.';
  @override
  String get urenKiezen =>
      'Elige tus horas baratas';
  @override
  String get uurprijzenNogNiet =>
      "Los precios por hora de este día aún no están. Los de mañana suelen llegar a lo largo de la tarde o de la noche.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "No hay conexión, así que los precios por hora de este día no han llegado.";
  @override
  String dektMetZon(int pct) => 'El sol cubre ${approxPrefix}el ${percent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} sol';
  @override
  String morgenTijd(String tijd) => 'mañana $tijd';
  @override
  String startMorgenRond(String tijd) => 'Arranca mañana hacia ${_las(tijd)}';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Tu distribuidora está en el este de Dinamarca (DK2) y tu localidad en el oeste (DK1). La app usa los precios de tu distribuidora.'
      : 'Tu distribuidora está en el oeste de Dinamarca (DK1) y tu localidad en el este (DK2). La app usa los precios de tu distribuidora.';
  @override
  String get teWeinigZonKort =>
      'Tus placas producen muy poca energía para tus electrodomésticos.';
  @override
  String get huisOnder16 =>
      '¿Tienes menos de 16 años? Pregunta primero a tu madre o a tu padre.';
  @override
  String get huisQrUitleg =>
      '¿Tienes al lado el otro teléfono? Escanea este código con él: toca «Tengo un código» y luego «Escanear el código».';
  @override
  String get huisQrLabel =>
      'Código QR. Escanéalo con el otro teléfono';
  @override
  String get huisScan =>
      'Escanear el código';
  @override
  String get huisScanUitleg =>
      'Apunta la cámara al código QR del otro teléfono.';
  @override
  String get huisGeenCamera =>
      'La cámara no funciona aquí. Pega o escribe el código.';
  @override
  String get kwhWatIs =>
      '¿Qué es un kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'El kWh es una cantidad de electricidad. La app cuenta un lavado como unos $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Cuanto más larga la barra, más sol ese día.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      '${isToday ? 'Hoy' : 'Mañana'} tus placas producen muy poca energía para tus electrodomésticos. Ponlos cuando te venga bien.';
  @override
  String get zonVergelijk =>
      clockTexts('Comparado con un momento normal entre las 07:00 y las 22:00: solo cuenta como ahorro la energía extra de tu propio sol.');
  @override
  String get checkMeldingKlaar => 'La próxima notificación está programada';
  @override
  String get checkMeldingGeen =>
      'Ahora no hay ninguna notificación programada. Es normal si no se acerca un buen momento o si no es uno de tus días de aviso.';
  @override
  String get checkGeplandGeenPanelen =>
      'No hay notificación de la mañana programada. Es normal si hoy ya no queda ningún momento barato o si hoy no es uno de tus días de aviso.';
  @override
  String proefStartKort(int dagen) =>
      'La prueba empieza cuando tocas el botón y dura $dagen días.';
  @override
  String get plaatsVraag =>
      '¿Dónde vives?';
  @override
  String get apparatenVraag =>
      '¿Qué electrodomésticos usas?';
  @override
  String get meldingGoedkoop =>
      'Envíame un aviso sobre las horas baratas';
  @override
  String get ogOpHetNet =>
      'Conectado a la red';
  @override
  String get koopGeeftJe =>
      'Con una sola compra tienes:';
  @override
  String get netbedrijfGeen =>
      'No hay ninguna distribuidora con este nombre.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Comparado con tu costumbre: el precio medio de $uren de ese día.';
  @override
  String planScheeltGewoonte(String money) =>
      'Comparado con tu costumbre, este plan te ahorra unos $money';
  @override
  String get netbedrijfVraag =>
      'Tu distribuidora';
  @override
  String get netbedrijfHint =>
      'El nombre aparece en tu factura.';
  @override
  String get netbedrijfZoek =>
      'Buscar';
  @override
  String get netbedrijfNietGeladen =>
      'No se pudo cargar la lista. Comprueba tu conexión a internet y vuelve a intentarlo.';
  @override
  String get contractCheckTitel =>
      '¿Te conviene tu contrato?';
  @override
  String get contractCheckKanNiet =>
      '¿Te conviene tu contrato? Para este contrato la app todavía no puede calcularlo.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Ciclos el mes pasado: $beurten. Con tus horas baratas costaron ${approx(eigen)}, con un solo precio ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Ciclos desde el $sinds: $beurten. Con tus horas baratas costaron ${approx(eigen)}, con un solo precio ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Ciclos el mes pasado: $beurten de $nodig. La comprobación del contrato aparece a partir de $nodig ciclos.';
  @override
  String get contractCheckPast =>
      'Para estos electrodomésticos, tu contrato te conviene.';
  @override
  String get contractCheckNiet =>
      'Para estos electrodomésticos, un solo precio habría sido más barato.';
  @override
  String get contractCheckScope =>
      'Solo para tu lavadora, lavavajillas y secadora. El resto de tu electricidad no cuenta.';
  @override
  String get prijsEenVergelijk =>
      'Un solo precio todo el día (para comparar)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Aviso cuando se abarata';
  @override
  String get nuGoedkoopUitleg =>
      'Cuando empiezan las horas baratas y aún no has indicado que tu aparato está en marcha.';
  @override
  String get nuGoedkoopTitel =>
      'Barato ahora';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Buen momento para: $apparaten. Barato hasta ${_las(tot)}.';
  @override
  String proefStartTitel(int dagen) =>
      'Prueba SunMoment gratis durante $dagen días';
  @override
  String proefStartUitleg(int dagen) =>
      'La prueba empieza cuando tocas el botón y dura $dagen días. Después solo sigue gratis el momento más soleado de hoy.';
  @override
  String get proefStartDicht =>
      'Después de la prueba, esto queda bloqueado hasta que compres la app:';
  @override
  String proefStartPrijs(String prijs) =>
      'La versión completa cuesta $prijs, en un solo pago. Sin suscripción.';
  @override
  String proefStartKnop(int dagen) =>
      'Empezar $dagen días gratis';
  @override
  String proefGestart(int dagen) =>
      'Tu prueba ha empezado: todo está abierto durante $dagen días.';
  @override
  String proefUitlegVast(int dagen) =>
      'La prueba dura $dagen días desde el día en que la empezaste.';
  @override
  String get winkelWegIos =>
      'Ahora no se puede conectar con el App Store. Abre el App Store, comprueba que has iniciado sesión y vuelve a intentarlo.';
  @override
  String get geenAankoopIos =>
      'No se ha encontrado ninguna compra en esta cuenta de Apple.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Última actualización automática: $tijd. Abre SunMoment de vez en cuando para que tus notificaciones sigan llegando.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'La notificación de ${_las(tijd)} aún no ha llegado.';
  @override
  String get hulpIntroIos =>
      'Así sigues recibiendo tus notificaciones:';
  @override
  List<String> get hulpStappenIos => const [
        'Abre SunMoment de vez en cuando. Así la app prepara las notificaciones de los próximos días.',
        'Comprueba que las notificaciones están activadas: Ajustes → Notificaciones → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Activa Actualización en segundo plano: Ajustes → General → Actualización en segundo plano → SunMoment. El modo de bajo consumo la pausa.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Mantén pulsado un espacio vacío de la pantalla de inicio. Después añade el widget de SunMoment.';
  @override
  String get vooruitTitel =>
      'Puede que haya sol hoy';
  @override
  String get vooruitTekst =>
      'La previsión del tiempo es antigua. Abre SunMoment y verás el plan de hoy.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'En tu periodo de prueba: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten ciclo', other: '$beurten ciclos'),
        if (tips > 0) _plural(tips, one: '$tips consejo', other: '$tips consejos'),
      ].join(' y ')}, ${approxKwh(kwh)} consumidos${geld == null ? '' : '. Eso te ahorró unos $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) => _plural(beurten,
      one: 'Falta ${approx(beurten)} ciclo para recuperar $prijs.',
      other: 'Faltan ${approx(beurten)} ciclos para recuperar $prijs.');
  @override
  String proefAlTerug(String prijs) =>
      'Según la estimación, ya es más que los $prijs que cuesta SunMoment.';
  @override
  String get terugverdiendTitel =>
      'SunMoment ya se ha pagado solo (estimación)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Desde que empezaste te ha ahorrado ${approx(bespaard)}. SunMoment costó $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Así funciona: la app elige los días más soleados, unos 2 o 3 por semana, ${timer ? 'y te dice a cuántas horas poner el temporizador' : 'y te dice a qué hora encender el aparato'}. ¿Día gris? Entonces te dice si vale la pena esperar.${knop ? ' Toca «${timer ? timerGezet : gedaan}» cuando lo hagas; no hace falta recordar nada más.' : ''}'
      : 'Así funciona: cada día ves qué puedes hacer hoy para ahorrar. Toca el botón cuando lo hagas: así la app cuenta lo que ahorras.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Luz barata hoy' : 'Luz barata mañana'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'La hora da igual';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Batería esta noche: ${approxPercent(pct)}' : 'Batería mañana por la noche: ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Con tu precio de la luz, la hora da igual. Por eso la app no envía notificaciones.';
  @override
  String get ritmeElkeDag => 'Cada día';
  @override
  String get panelenOngeveer => '¿Más o menos cuántas placas?';
  @override
  String panelenGeschat(String panelen) =>
      'La app calcula entonces con $panelen. El plan es una estimación.';
  @override
  String get meerDetails => 'Más detalles';
  @override
  String get meesteZon => 'más sol';
  @override
  String get panelenVraag =>
      '¿Tienes placas solares?';
  @override
  String get contractVraag =>
      '¿Cómo pagas la luz?';
  @override
  String get contractEen =>
      'El mismo precio todo el día';
  @override
  String get contractVast =>
      'Más barata en horas fijas';
  @override
  String get contractUur =>
      'Un precio distinto cada hora o cuarto de hora';
  @override
  String get contractHint =>
      'Mira tu factura. Dos o más precios distintos por kWh: más barata en horas fijas. Un precio, o dos veces el mismo precio: el mismo precio todo el día.';
  @override
  String get contractDk =>
      clockTexts('Casi todas las distribuidoras cobran más de 17:00 a 21:00. La app lo tiene en cuenta.');
  @override
  String get contractUurGeen =>
      "La app no puede mostrar los precios por hora de tu zona. Míralos en la app de tu comercializadora.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Por ahora la app ya no muestra aquí los precios por hora: ya no podemos usar esos precios. Míralos en la app de tu comercializadora.";
  @override
  String get welkeUren =>
      '¿Qué horas son más baratas?';
  @override
  String get eigenUren =>
      'Mis propias horas';
  @override
  String get goedkoopVan =>
      'Barato desde';
  @override
  String get goedkoopTot =>
      'hasta';
  @override
  String get weekendGoedkoop =>
      'Barato todo el fin de semana';
  @override
  String get extraBlok =>
      'Otro tramo barato';
  @override
  String get weekendEigenUren =>
      'Otras horas baratas el fin de semana';
  @override
  String get seizoenEigenUren =>
      'Otras horas baratas en verano o en invierno';
  @override
  String get seizoenUitleg =>
      'Elige los meses con otras horas. En los demás meses valen las horas de arriba.';
  @override
  String get seizoenMaanden =>
      '¿En qué meses?';
  @override
  String get seizoenGeenMaand =>
      'Elige al menos un mes. Sin un mes, estas horas no valen nunca.';
  @override
  String get seizoenWeekendVoorrang =>
      'El fin de semana vale lo que elegiste para el fin de semana, también en estos meses.';
  @override
  String get nlVoorstel =>
      'Suele ser así. En algunas regiones es distinto: mira tu contrato.';
  @override
  String get prijzenVraag =>
      '¿Cuánto cuesta un kWh? Puedes dejarlo vacío.';
  @override
  String get bandLaag =>
      'Gratis o muy barato';
  @override
  String get bandDal =>
      'Horas baratas';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Una parte del programa funciona en las horas baratas ($tijd).";
  @override
  String get bandMidden =>
      'Horas normales';
  @override
  String get bandPiek =>
      'Horas caras';
  @override
  String get prijsPerKwh =>
      'Precio por kWh';
  @override
  String get geenGoedkoopMoment =>
      'Hoy ya no cabe ningún momento barato.';
  @override
  String get heleDagGoedkoop =>
      'Hoy se aplica todo el día tu tarifa más baja. La hora da igual.';
  @override
  String get eenPrijs =>
      'Pagas el mismo precio todo el día, así que la hora da igual.';
  @override
  String get prijsUitnodiging =>
      'Pon tus precios y verás cuánto ahorras.';
  @override
  String get prijzenInvullen =>
      'Poner precios';
  @override
  String get goedkoopTitel =>
      'Horas baratas y consejos';
  @override
  String get goedkoopUitleg =>
      clockTexts('Comparado con el precio medio de 07:00 a 22:00 de ese día.');
  @override
  String get tipKop =>
      'Consejo';
  @override
  String get tipWas30 =>
      'Lava a 30\u00A0°C en vez de 40\u00A0°C. Así gastas solo entre un tercio y la mitad de la electricidad.';
  @override
  String get tipWasEco =>
      'Elige el programa eco 40-60. Gasta de media un 25\u00A0% menos de luz que el de algodón.';
  @override
  String get tipWasVol =>
      'Lava siempre con el tambor lleno.';
  @override
  String get tipVaatEco =>
      'Pon el lavavajillas en eco. Ahorra más del 25\u00A0% de luz.';
  @override
  String get tipVaatVol =>
      'Pon el lavavajillas solo cuando esté completamente lleno. Así funciona menos veces: siempre lleno en vez de lleno a tres cuartos ahorra casi un 20\u00A0% de luz.';
  @override
  String get tipVoorspoelen =>
      'No enjuagues los platos antes con agua caliente.';
  @override
  String get tipLijn =>
      'Hoy hace sol. Tiende la ropa fuera en vez de usar la secadora.';
  @override
  String get tipWarmtepomp =>
      'Una secadora con bomba de calor gasta más o menos un 70\u00A0% menos de luz que una normal.';
  @override
  String get doeIk =>
      'Lo hago';
  @override
  String get nietVoorMij =>
      'No es para mí';
  @override
  String get tipGeteld =>
      'Contado';
  @override
  String contractHintLand(String naam) =>
      'En tu factura se llama: $naam.';
  @override
  String bron(String b) =>
      'Fuente: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} en las horas baratas';
  @override
  String tipScheelt(String x) =>
      'Ahorra ${approx(x)} cada vez.';
  @override
  String goedkoopWeek(int n) =>
      'Esta semana $n× en las horas baratas';
  @override
  String tipsAantal(int n) =>
      'Consejos seguidos: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Barato: $uren${weekend ? ', todo el fin de semana' : ''}${zondag ? ', todo el domingo' : ''}${feestdagen ? ' y los festivos' : ''}';
  @override
  String get huisNieuweCode =>
      'Crear un código nuevo para conectar';
  @override
  String get huisNieuweCodeVraag =>
      'Hazlo si alguien tiene el código y no debería ver tus ciclos, por ejemplo en un teléfono antiguo. Después, este teléfono solo usa el código nuevo. Pide a los demás del hogar que introduzcan pronto el código nuevo una vez: hasta entonces, quien tenga el código antiguo aún puede ver lo que comparten.';
  @override
  String get huisNieuweCodeKnop =>
      'Crear código nuevo';
  @override
  String get huisNieuweCodeGemaakt =>
      'Código nuevo creado. Envíalo a los demás del hogar.';
  @override
  String get huisVerhuisd =>
      'Alguien de tu hogar ha creado un código nuevo. Pide el código nuevo e introdúcelo abajo.';
  @override
  String get huisOpnieuwKoppelen =>
      'Tras restaurar una copia de seguridad, este teléfono ya no está conectado. Vuelve a conectarlo.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Notificación programada para ${_las(tijd)}.',
        DayNote.sent => 'Notificación enviada a ${_las(tijd)}.',
        DayNote.heldBack => 'La notificación de ${_las(tijd)} aún no ha llegado: Android la retiene.',
        DayNote.off => 'Sin notificación: la notificación de la mañana está desactivada.',
        DayNote.quiet => 'Sin notificación: las notificaciones están en pausa.',
        DayNote.noForecast => 'Sin notificación: aún no había previsión.',
        DayNote.trialOver => 'Sin notificación: la prueba ha terminado.',
        DayNote.trialNotStarted => 'Sin notificación: la prueba aún no ha empezado.',
        DayNote.otherZone => 'Sin notificación: tu teléfono estaba en otra zona horaria.',
        DayNote.noGoodMoment => 'Sin notificación: ningún buen momento con sol.',
        DayNote.rhythm => 'Sin notificación: no es uno de tus días más soleados.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Sin notificación: el mismo sol que los días anteriores, cuando ya recibiste una.',
        DayNote.notRun => 'Sin notificación: la app no pudo planificar.',
      };
  @override
  String get meldingPerDag => 'Día a día';
  @override
  String get checkAllesGoed => 'En este teléfono todo está listo para la notificación.';
  @override
  String get fixMeldingen => 'Activar notificaciones';
  @override
  String get fixBatterij => 'Abrir ajuste de batería';
  @override
  String fixUitleg(String merk) => 'Ayuda para $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} de tu propio sol';
  @override
  String planScheelt(String money) => 'Este plan te ahorra unos $money';
  @override
  String get overzichtTitel =>
      "Tu ahorro";
  @override
  String get dezeWeek => 'Esta semana';
  @override
  String get dezeMaand => 'Este mes';
  @override
  String get sindsBegin => 'Desde el principio';
  @override
  String waardVanaf(String money, int year) =>
      'Cuando acabe el balance neto ($year), la misma cantidad de sol propio valdrá ${approx(money)}. Lo que hagas hasta entonces sigue dentro del balance neto.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Estimación: lo que gasta más o menos cada ciclo. Dinero: la energía extra de tu propio sol, por lo que vale de más un kWh de ella frente a uno vertido a la red.'
      : 'Estimación: lo que gasta más o menos cada ciclo.';
  @override
  String get overzichtSamen =>
      'La semana y el mes cuentan todo tu hogar. Desde el principio: solo tus ciclos.';
  @override
  String get voorwaarden => 'Condiciones';
  @override
  String get koopGeldTerug =>
      "¿No te convence? En los 14 días siguientes a la compra te devolvemos el dinero.";
  @override
  String get ogVraag =>
      "Sin conexión a la red eléctrica (casa, cabaña, barco, autocaravana)";
  @override
  String get ogVraagUitleg =>
      'Para una cabaña, un barco, una autocaravana o una casa solo con placas y batería. La app cuenta entonces en kWh y batería, no en dinero.';
  @override
  String get ogTitel =>
      'Aislada de la red y batería';
  @override
  String ogKort(String kwh, int pct) =>
      'Batería $kwh\u00A0kWh, ${percent(pct)} utilizable';
  @override
  String get ogBatterijKwh =>
      '¿Qué tamaño tiene tu batería?';
  @override
  String get ogBatterijKwhHint =>
      'Voltios × Ah ÷ 1000. Por ejemplo, 12\u00A0V × 200\u00A0Ah = 2,4\u00A0kWh.';
  @override
  String get ogSoort =>
      'Tipo de batería';
  @override
  String get ogLithium =>
      'Litio (LiFePO4)';
  @override
  String get ogLood =>
      'Plomo-ácido, AGM o gel';
  @override
  String ogBruikbaar(int pct) =>
      'Usas como mucho el ${percent(pct)} de la batería';
  @override
  String get ogBruikbaarUitleg =>
      'Una batería de plomo dura mucho menos si la descargas por debajo de la mitad. También se desgasta si pasa mucho tiempo sin cargarse del todo. Cárgala por completo de vez en cuando.';
  @override
  String get ogVerbruik =>
      'Consumo diario sin los aparatos grandes';
  @override
  String get ogVerbruikUitleg =>
      'Nevera, luces, bomba, cargas y tu propio inversor. No la lavadora: esa la planifica la app.';
  @override
  String get ogSchatten =>
      'Ayúdame a calcular';
  @override
  String ogApparaat(int n) =>
      'Aparato $n';
  @override
  String get ogWatt =>
      'Vatios';
  @override
  String get ogUren =>
      'Horas al día';
  @override
  String ogSchatting(String kwh) =>
      'En total ${approxKwh(kwh)} al día';
  @override
  String get ogOmvormer =>
      '¿Cuántos vatios puede dar tu inversor?';
  @override
  String get ogOmvormerUitleg =>
      'Está en la placa de características. Déjalo vacío si no lo sabes.';
  @override
  String get ogWaarschuw =>
      'Avísame la tarde antes de un día ajustado';
  @override
  String get ogKaartTitel =>
      'Tu batería';
  @override
  String ogNu(int pct) =>
      'Ahora ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Esta noche ${approxPercent(pct)}' : 'Mañana por la noche ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Sobra hoy: ${approxKwh(kwh)} para la colada.' : 'Sobra mañana: ${approxKwh(kwh)} para la colada.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Hoy alcanza para tu consumo básico, pero queda poco para aparatos grandes.' : 'Mañana alcanza para tu consumo básico, pero queda poco para aparatos grandes.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Hoy falta energía: gasta poco o ten listo el generador.' : 'Mañana falta energía: gasta poco o ten listo el generador.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Desde el ${weekdagLang(weekday)} irá justo. Mejor lava antes.';
  @override
  String get ogGeschat =>
      'Estimación: la app no sabe cuánta carga tiene tu batería.';
  @override
  String get ogStandKnop =>
      '¿Cuánta carga tiene ahora?';
  @override
  String get ogStandVraag =>
      '¿Cuánta carga tiene ahora tu batería?';
  @override
  String get ogStandUitleg =>
      'Mira el monitor de la batería o el inversor.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Hoy no cabe en tu batería: $names.' : 'Mañana no cabe en tu batería: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Demasiado potente para tu inversor: $names.';
  @override
  String get ogKoudeWas =>
      "Un lavado en frío no calienta el agua y necesita mucha menos electricidad.";
  @override
  String get ogMeldingTitel =>
      'Mañana irá justo';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Tu batería probablemente se vacíe mañana hacia ${_las(tijd)}. Gasta poco o ten listo el generador.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Tu batería probablemente se vacíe mañana. Gasta poco o ten listo el generador.' : 'Tu batería baja mañana a ${approxPercent(pct)}. Mejor gasta poco.';
  @override
  String get prijsKop => 'Tarifa dinámica';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Hora más barata${nacht ? ' (esta noche)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'La luz es cara ${isToday ? 'hoy' : 'mañana'}, $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "El precio de mercado es negativo ${isToday ? "hoy" : "mañana"} de $van a $tot: es la electricidad más barata del día. Si algo tiene que funcionar de todos modos, ponlo entonces.";
  @override
  String prijsNegatiefNu(String tot) =>
      "El precio de mercado es negativo ahora, hasta ${_las(tot)}: es la electricidad más barata del día. Si algo tiene que funcionar de todos modos, ponlo ahora.";
  @override
  String get prijsBron =>
      'Precios del mercado (tarifa dinámica): Energinet (www.energidataservice.dk), CC BY 4.0. La app los ordena por día.';
  @override
  String get schattingLabel =>
      "Estimación";
  @override
  String get schattingLabelUitleg =>
      "Estimación, no el precio de mercado. Toca para ver la explicación.";
  @override
  String get schattingUitlegTitel =>
      "Así hacemos esta estimación";
  @override
  String get schattingKopEigen =>
      "Un cálculo propio";
  @override
  String get schattingKopHoe =>
      "Cómo calculamos";
  @override
  String get schattingKopGoed =>
      "¿Es buena la estimación?";
  @override
  String get schattingKopBronnen =>
      "Fuentes";
  @override
  String get schattingKopNiet =>
      "Lo que no usamos";
  @override
  String get schattingEigen =>
      "Los precios por hora de la app son una estimación que hace SunMoment. No es el precio real del mercado, y el precio real puede ser distinto. Por eso, con una estimación, no ves un importe de lo que te cuesta un kWh.";
  @override
  String get schattingMethodeNu =>
      "El mercado eléctrico publica cada día los precios por hora de mañana. La app no tiene esos precios para tu país, así que los calculamos nosotros. Partimos de los precios de mercado de países vecinos, tal como Energinet los publica con una licencia abierta, y los ajustamos con previsiones de viento, sol y consumo eléctrico en Alemania y Dinamarca.";
  @override
  String get schattingMethodeVooruit =>
      "Para los días que aún no tienen precio, calculamos por adelantado. Solo miramos los precios reales de los últimos días en esa zona, y el día y la hora. Aquí no usamos previsiones del tiempo. Cuanto más lejos, menos seguro.";
  @override
  String schattingFout(String cent) =>
      "De media, la estimación se alejó del precio real unos $cent céntimos por kWh.";
  @override
  String schattingTop3(int n) =>
      "Si miras las 3 horas más baratas de un día, la estimación acertó de media $n de cada 10.";
  @override
  String schattingBand(int n) =>
      "A veces ves un intervalo: «probablemente entre … y …». En $n de cada 10 casos el precio real estuvo dentro de ese intervalo.";
  @override
  String get schattingNietTeMeten =>
      "No podemos medirlo para tu propio país, porque no tenemos el precio real. Por eso lo medimos en zonas parecidas donde sí conocemos el precio real. En tu país la estimación puede alejarse más.";
  @override
  String get schattingAchterafGemeten =>
      "Lo medimos comparando después la estimación con el precio real.";
  @override
  String schattingGemetenOp(String waar) =>
      "Medido en: $waar.";
  @override
  String get schattingZekerHoog =>
      "Fiabilidad: alta.";
  @override
  String get schattingZekerMiddel =>
      "Fiabilidad: media. Usa la estimación como orientación, no como promesa.";
  @override
  String get schattingZekerLaag =>
      "Fiabilidad: baja. Usa la estimación solo como orientación aproximada.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Estas cifras se actualizaron el $datum.";
  @override
  String get schattingBronnenUitleg =>
      "La estimación es nuestro propio trabajo, hecho con datos abiertos. Hemos modificado esos datos. Sus autores no hicieron ni aprobaron la estimación.";
  @override
  String get schattingNiet =>
      "No se envía nada sobre ti: la app solo descarga el archivo de tu zona de precio, que es igual para todos allí. Como en cualquier solicitud, el servidor ve tu dirección IP (consulta la política de privacidad). No usamos datos de pago del mercado eléctrico, solo datos abiertos con licencia o con permiso por escrito.";
  @override
  String get schattingTwijfel =>
      "¿Tienes dudas? Mira la app de tu comercializadora: ahí está tu precio real.";
  @override
  String get schattingWebsite =>
      "Más explicación en nuestra web";
  @override
  String get schattingNietBeschikbaar =>
      "Ahora no hay una estimación del precio por hora para tu zona. La app no usa entonces precios por hora.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "En zonas parecidas a la tuya, la estimación se alejó de media unos $cent céntimos por kWh del precio de mercado real.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Qué horas serán exactamente las más baratas es difícil de decir con unos días de antelación. De las 3 horas más baratas de un día, la estimación solo acertó de media $n de cada 10, más o menos igual que mirar simplemente la semana anterior. La estimación dice sobre todo si un día será barato o caro.";
  @override
  String get schattingAchtervoegsel =>
      " (estimación)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Los precios por hora en Nueva Zelanda no llegan hasta el mismo día, normalmente a lo largo de la mañana.";
  @override
  String get prijsBronNz =>
      "Precios por hora en Nueva Zelanda: previsión de la Electricity Authority, CC BY 4.0. La app los ordena por día.";
  @override
  String prijsBronPse(String dag) =>
      "Precios por hora en Polonia: RCE de PSE S.A. (raporty.pse.pl), consultados el $dag. La app ha procesado los datos y los ordena por día.";
  @override
  String get prijsOntarioRpp =>
      "La mayoría de los hogares de Ontario pagan una tarifa fija por franjas horarias. Elige esto solo si tu precio de la electricidad sigue al mercado cada hora.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Previsiblemente barato${nacht ? ' (esta noche)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "El precio mayorista previsto es negativo ${isToday ? "hoy" : "mañana"} de $van a $tot: probablemente es la electricidad más barata del día. Si algo tiene que funcionar de todos modos, ponlo entonces.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "El precio mayorista previsto es negativo ahora, hasta ${_las(tot)}: probablemente es la electricidad más barata del día. Si algo tiene que funcionar de todos modos, ponlo ahora.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Precio mayorista previsto durante el ciclo: de media $prijs por kWh. En un momento normal ($van–$tot) ese día: de media $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Precio mayorista previsto por debajo de 0: $venster";
  @override
  String get prijsBronIeso =>
      "Precios por hora en Ontario: IESO. © Independent Electricity System Operator; consulta las condiciones de uso en www.ieso.ca. La app los ordena por día.";
  @override
  String get prijsSchattingBron =>
      'Precios por hora estimados: nuestra propia estimación, no el precio de la bolsa. Hecha con precios de bolsa de países vecinos (Fuente: Energinet, www.energidataservice.dk) y previsiones alemanas (Fuente: Bundesnetzagentur | SMARD.de), CC BY 4.0, modificados. El precio real puede ser distinto.';
  @override
  String get prijsBronAemo =>
      'Precios del mercado (tarifa dinámica) en Australia. Fuente: AEMO. La app los ordena por día.';
  @override
  String tariefBedoelJe(String amount) =>
      'Es demasiado para 1 kWh. ¿Querías decir $amount?';
  @override
  String get tariefTitel =>
      'Tu precio de la luz';
  @override
  String get tariefPrijsKort =>
      'Precio por kWh';
  @override
  String get tariefPrijsVraag =>
      '¿Cuánto pagas por kWh? Con impuestos e IVA. Viene en tu factura.';
  @override
  String get tariefTerugKort =>
      'Compensación por kWh vertido';
  @override
  String get tariefTerugVraag =>
      '¿Cuánto te pagan o te descuentan en la factura por cada kWh que viertes a la red (también con compensación de excedentes)? Si no recibes nada, pon 0.';
  @override
  String get tariefSaldeerVraag =>
      'Tengo balance neto / mi contador gira hacia atrás';
  @override
  String get tariefSaldeerUitleg =>
      'Cada kWh que viertes a la red descuenta un kWh entero que tomas de ella, al mismo precio. No es la compensación simplificada.';
  @override
  String get tariefSaldeerTot =>
      '¿Hasta finales de qué año?';
  @override
  String get tariefWeetNiet =>
      'No lo sé';
  @override
  String get btwFout =>
      "Escribe un porcentaje de 0 a 50, por ejemplo 21 o 10,5.";
  @override
  String get tariefFout =>
      'Escribe un importe por kWh, con coma o punto.';
  @override
  String tariefSchatting(String gap) =>
      'Estimación para tu país: un kWh que usas tú vale unos $gap más que uno vertido a la red.';
  @override
  String get balkonVergoedingEigenTarief =>
      '¿Te pagan algo por la luz que viertes a la red? Entonces escribe tu propia tarifa.';
  @override
  String get tariefUitnodiging =>
      'Escribe tu precio de la luz y verás lo que aporta.';
  @override
  String get tariefInvullen =>
      'Escribir precio de la luz';
  @override
  String get metJouwTarief =>
      'con tu tarifa';
  @override
  String get tariefSaldeert =>
      'Mientras tengas balance neto, elegir la hora ahorra poco en tu factura.';
  @override
  String get tariefGeenVerschil =>
      'Con tu tarifa, usar la electricidad tú no vale más que verterla. Elegir la hora aporta entonces poco.';
  @override
  String maandBespaard(String money) =>
      'Eso te ahorró ${approx(money)}';
  @override
  String get tariefWissen =>
      'Borrar';
  @override
  String maandNaam(int month) => const [
        'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio',
        'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
      ][month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} con tu sol';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Juntos: ' : ''}$runs× con tu sol, '
      'en ${_plural(days, one: '$days día', other: '$days días')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Unos $kwh\u00A0kWh usados en un buen momento (estimación)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Juntos: ' : ''}$runs× con tu sol esta semana, '
      'en ${_plural(days, one: '$days día', other: '$days días')}';
  @override
  String get kaartSluiten => 'Cerrar';
  @override
  String datumKort(DateTime d) => '${d.day} ${const [
        'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sept',
        'oct', 'nov', 'dic'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday).toLowerCase()} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 días';
  @override
  String get pauzeWeek => '1 semana';
  @override
  String get pauze2Weken => '2 semanas';
  @override
  String get pauzeDatum => 'Elegir fecha…';
  @override
  String pauzeTot(String datum) => 'En pausa hasta el $datum incluido';
  @override
  String pauzeKort(String datum) => 'en pausa hasta el $datum incluido';
  @override
  String pauzeVandaag(String datum) =>
      'Notificaciones en pausa hasta el $datum incluido';
  @override
  String pauzeCheck(String datum) =>
      'Tus notificaciones están en pausa hasta el $datum incluido.';
  @override
  String get pauzeWeerAan => 'Reactivar';
  @override
  String get snelMorgenKort => 'Mañana';
  @override
  String get snelMorgenLang => 'Plan de mañana';
  @override
  String get snelDelenKort => 'Compartir';
  @override
  String get snelDelenLang => 'Compartir el plan';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Tu kit solar de balcón no tenía tanto sol desde el ${d.day} de ${maandNaam(d.month)}.'
      : 'Tu tejado no tenía tanto sol desde el ${d.day} de ${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Tu kit solar de balcón no tenía tanto sol desde hace $maanden meses.'
      : 'Tu tejado no tenía tanto sol desde hace $maanden meses.';
  @override
  String get perWeekKop => 'Por semana';
  @override
  String get perWeekGeleerd => 'Son las veces que los has puesto.';
  @override
  String get kloptGisteren => '¿Acertó ayer?';
  @override
  String get weetJePrecies => '¿Sabes la cifra exacta? Introduce los kWh';
  @override
  String get nietPerWeek => 'nunca';
  @override
  String zetTimerOp(String uren) => 'Programa el inicio a $uren';
  @override
  String klaarRondZin(String tijd) => 'Termina hacia ${_las(tijd)}.';
  @override
  String startZelfRond(String tijd) =>
      'Arranca automáticamente hacia ${_las(tijd)}.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      '${_plural(n, one: 'Prográmalo', other: 'Prográmalos')} '
      '${vanaf == null ? 'mañana por la mañana' : 'mañana, a partir de ${_las(vanaf)}'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Tu plan para ${isToday ? 'hoy' : 'mañana'}';
  @override
  String get kiesEerstTimer => 'Primero elige cómo se programa';
  @override
  String voorstelLabel(String namen) => 'propuesta: $namen';

  @override
  String opbrengstNogDagen(int n) =>
      'Guardado. ${_plural(n, one: 'Falta $n día', other: 'Faltan $n días')} y la previsión se adaptará a tus placas.';
  @override
  String get opbrengstLeert =>
      'Guardado. La previsión se adapta a tus placas.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'La app ahora prevé un ${percent(pct)} ${lager ? 'menos' : 'más'}. Lo ha aprendido de ${_plural(dagen, one: '$dagen día', other: '$dagen días')} que has introducido.';
  // begin il
  @override
  String get ilTitel =>
      'Aprender de tu inversor';
  @override
  String get ilUitleg =>
      'Por la noche, la app lee cuánta electricidad han producido tus placas ese día. Así la previsión se ajusta cada vez mejor a tu tejado. El aparato tiene que medir todas tus placas.';
  @override
  String get ilWacht =>
      'Todavía no hay ningún día completo medido. Abre la app dos noches seguidas, después de la puesta de sol y en casa.';
  @override
  String ilControle(int n) =>
      'Días medidos: $n de 5. Después, la app aprende de ellos.';
  @override
  String ilAnders(String paneel) =>
      'La medición está muy lejos de lo que prevé la app. Por eso la app no aprende de ella. ¿Mide el aparato todas tus placas? ¿Son correctos tus datos en «$paneel»?';
  @override
  String ilLeert(int n) =>
      'La app aprende de tus placas. Días medidos: $n.';
  @override
  String get ilWeg =>
      'Los días medidos se han borrado. Lo que has introducido tú se queda.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'La app ahora prevé un ${percent(pct)} ${lager ? 'menos' : 'más'}. Lo ha aprendido de tu producción medida.';
  @override
  String get ilFactorGoed =>
      'La previsión coincide con tu producción medida.';
  @override
  String ilMarge(int pct) =>
      'En 4 de cada 5 días, tus placas dieron como mucho un ${percent(pct)} más o menos de lo previsto.';
  @override
  String ilWaakhond(String titel) =>
      '¿Está activado «$titel»? Entonces también cuenta lo que mide la propia app. Lo que introduces tú tiene prioridad.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'La previsión coincide con lo que has introducido (${_plural(dagen, one: '$dagen día', other: '$dagen días')}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Aprovecha ${isToday ? 'hoy' : 'mañana'}: después, probablemente '
      '${switch (n) { 2 => 'dos', 3 => 'tres', _ => 'unos' }} días con mucho menos sol.';
  @override
  String get grijsNa => ' Después, menos sol.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Por semana: $lijst.${geleerd ? ' Son las veces que los has puesto.' : ''}';
  @override
  String get voorstelAanpassen => 'Cambiar';
  @override
  String get hoeVaakPerWeek =>
      '¿Cuántas veces por semana funciona cada aparato?';
  @override
  String get geenVoorstel => 'Sin propuesta';
  @override
  String heroTimerNu(String namen) => 'Programa ahora: $namen';
  @override
  String heroAanNu(String namen) => 'Enciende ahora: $namen';
  @override
  String get statusTimerNu => 'Programa ya';
  @override
  String get statusAanNu => 'Enciende ya';
  @override
  String get timerGezet => 'Programado';
  @override
  String timerGezetRond(String tijd) =>
      'Programado · arranca hacia ${_las(tijd)}';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => '$apparaat: inicio programado';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Previsto ${isToday ? 'hoy' : 'mañana'}: ${approxKwh(kwh)} de tu tejado';

  @override
  String get koopGratis => 'Sigue gratis: el momento más soleado de hoy.';
  @override
  String get koopOok => 'Con una sola compra tienes también:';
  @override
  List<String> get koopPunten => const [
        'Tu plan con la programación',
        'Las notificaciones',
        'Mañana y los próximos días',
        'El widget',
        'Coche y termo',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat en marcha';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Anotado.'
          : '$apparaat en marcha. Anotado.';
  @override
  String aangezetOm(String tijd) => 'En marcha desde ${_las(tijd)}';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat: en marcha';
  @override
  String get opbrengstFout => 'Escribe un número, por ejemplo 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Ayer la app preveía $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Eso es más de lo que tus placas pueden dar en un día. ¿Pone Wh? Entonces divide entre 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Horas de $plaats. Las notificaciones están en pausa mientras tu teléfono esté en otra zona horaria.';
  @override
  String zonweekBespaard(String money) =>
      'Ahorrado desde el principio: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'A partir de $year te ahorra unos $money';
  @override
  String get waakhond => 'Vigilancia de producción';
  @override
  String get waakhondUnknown =>
      'Aún no hay datos suficientes. Introduce de vez en cuando tu producción del día y la app comprobará si tus placas producen lo que deberían.';
  @override
  String waakhondHealthy(int pct) =>
      'Tus placas producen alrededor del ${percent(pct)} de lo que prevé la app. Todo parece normal.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Tus placas producen alrededor del ${percent(pct)} de lo que prevé la app, algo menos de lo normal. Vigílalas (¿sombra, suciedad?).';
  @override
  String waakhondCheck(int pct) =>
      'Desde hace un tiempo tus placas solo producen alrededor del ${percent(pct)} de lo que prevé la app. Revisa tu instalación: mira la app de tu inversor y llama a tu instalador mientras dure la garantía.';
  @override
  String get voerOpbrengstIn => 'Introducir la producción de ayer';
  @override
  String get opbrengstVraag =>
      '¿Cuántos kWh marcaba ayer la app de tu inversor?';
  @override
  String get opbrengstVeld => 'Producción de ayer';
  @override
  String get waakhondUitlegTitel => '¿Para qué sirve la vigilancia?';
  @override
  String get waakhondUitleg =>
      'Cada día la app calcula cuánta electricidad deberían producir tus placas.\n\nDe vez en cuando, introduce lo que marca la app de tu inversor. La vigilancia compara entonces las dos cifras. Solo cuentan los días con sol suficiente.\n\nEn cuanto hayas introducido al menos 5 de esos días, la vigilancia compara la media de los últimos días introducidos (20 como máximo) con lo que estaba previsto. Ves el resultado aquí, en la pantalla Hoy. Si es claramente más bajo, quizá haya un problema: un inversor que se apaga a menudo, una placa dañada, suciedad o una sombra nueva.\n\nLo que introduces también sirve para ajustar la previsión. Los días recientes cuentan más.\n\nSi no introduces nada, la vigilancia no hace nada.';
  @override
  String get begrepen => 'Entendido';
  @override
  String get opslaan => 'Guardar';
  @override
  String get annuleren => 'Cancelar';
  @override
  String get opbrengstBedankt => 'Guardado. La vigilancia lo tendrá en cuenta.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Hoy' : 'Mañana';
    final dayLower = isToday ? 'hoy' : 'mañana';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day, ${approxPercent(pct)} menos por el calor en tu kit solar de balcón (estimación).'
          : '$day, ${approxPercent(pct)} menos por el calor en tu tejado (estimación).',
      ExplanationKind.heavyClouds =>
        'Nubes densas $dayLower: tus placas producen poco.',
      ExplanationKind.mixedClouds =>
        '$day probablemente habrá nubes a ratos: el sol va y viene.',
      ExplanationKind.evenGrey =>
        '$day probablemente gris uniforme (niebla o una capa fina de nubes): tus placas rinden menos todo el día.',
      ExplanationKind.clearCool =>
        'Cielo despejado y bastante fresco: condiciones ideales para tus placas.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: cielo despejado, pero en esta época del año el sol está demasiado bajo para tu kit solar de balcón.'
          : '$day: cielo despejado, pero en esta época del año el sol está demasiado bajo para tu tejado.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Hoy soleado' : 'Hoy sol y nubes'}: $window';
  @override
  String get tikVoorPlan => ' Toca para ver todo tu plan.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Mañana soleado' : 'Mañana sol y nubes'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: programa esta noche a $uren. Así termina mañana hacia ${_las(tijd)}.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: programa esta noche a $uren. Así empieza mañana hacia ${_las(tijd)}.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: esta noche, pon la hora de fin a ${_las(tijd)}.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: enciende mañana a ${_las(tijd)}.';
  @override
  String avondTeVer(String name) =>
      '$name: aún falta demasiado para programarlo. Hazlo mañana por la mañana.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: aún falta demasiado para programarlo. Hazlo a partir de ${_las(tijd)}.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Poco sol hoy' : 'Poco sol mañana';
  @override
  String get widgetOud => 'Abre SunMoment para un plan nuevo';
  @override
  String widgetBijgewerkt(String tijd) => 'actualizado: $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'actualizado ${opDag(weekday)} a ${_las(tijd)}';
  @override
  String get widgetPinTitel => 'Añade SunMoment a tu pantalla de inicio';
  @override
  String get widgetPinUitleg => 'Consulta el plan de hoy sin abrir la app.';
  @override
  String get widgetPinKnop => 'Añadir widget';
  @override
  String get nietNu => 'Ahora no';

  @override
  String get feedbackTitel => 'Comentarios y ayuda';
  @override
  String get feedbackRij => 'Envíanos un mensaje';
  @override
  String feedbackNaar(String email) => 'Nuestro correo: $email';
  @override
  String get feedbackUitleg =>
      '¿Algo no va bien o tienes una idea? Tu mensaje sale desde tu propia app de correo o de mensajes. Escribe en tu idioma.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Algo no va bien',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idea',
    FeedbackKind.melding => 'No llega la notificación',
    FeedbackKind.anders => 'Otra cosa',
  };
  @override
  String get feedbackBericht => 'Tu mensaje';
  @override
  String get feedbackTechInfo => 'Adjuntar datos técnicos';
  @override
  String get feedbackTechUitleg =>
      'Ayuda a resolver problemas. Sin nombre ni dirección, pero sí tu lugar y tus ajustes: abajo ves exactamente lo que se adjunta. Tu app de correo sí envía tu dirección de correo.';
  @override
  String get feedbackVersturen => 'Enviar';
  @override
  String get feedbackKopieer => 'Copiar';
  @override
  String get feedbackGekopieerd =>
      'Copiado. Pégalo en un correo o un mensaje.';
  @override
  String get feedbackGeenApp =>
      'No se ha encontrado ninguna app para enviarlo. El texto está copiado: pégalo en un correo o un mensaje.';
  @override
  String get feedbackGeenAppVraag =>
      'No se encontró ninguna app para enviarlo. ¿Copiar el texto para pegarlo tú en un correo o mensaje?';
  @override
  String get techInfoKop => 'Datos técnicos (puedes borrarlos)';
  @override
  String get beoordeel => 'Valorar SunMoment';
  @override
  String get checkTitel => 'Comprobar notificaciones';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Las notificaciones de SunMoment están activadas'
      : 'Las notificaciones de SunMoment están desactivadas';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'La categoría «$naam» está activada'
      : 'La categoría «$naam» está desactivada en Android';
  @override
  String get checkBatterijOfStop =>
      "El ahorro de batería puede bloquear la notificación. ¿O forzaste la detención de SunMoment en los ajustes del teléfono? Entonces las notificaciones previstas desaparecen hasta que vuelvas a abrir la app.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Batería: sin restricciones'
      : 'El ahorro de batería puede bloquear la notificación';
  @override
  String checkGepland(bool ok) => ok
      ? 'La próxima notificación de la mañana está programada'
      : 'No hay notificación de la mañana programada. Es normal si hay poco sol o si no es uno de tus días más soleados.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'La app aún no se ha actualizado sola. Lo hará en menos de un día.'
      : 'Última actualización automática: $tijd';
  @override
  String get openAppInstellingen => 'Abrir los ajustes de la app';

  @override
  String weetjesTitel(Country c) => 'Conviene saber';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Enciende los electrodomésticos uno detrás de otro', 'La lavadora y el lavavajillas consumen más cuando calientan. Uno detrás de otro, tu energía solar cubre una parte mayor.');
  static const _weetje2 = ('Batería doméstica: haz cuentas primero', 'Una batería suele tardar muchos años en amortizarse. Haz las cuentas con tu propio consumo.');
  static const _weetje3 = ('Secadora solo cuando hay alguien en casa', 'Los expertos en seguridad aconsejan no poner la secadora cuando no hay nadie en casa. Pon un detector de humo en la habitación donde está.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'El balance neto termina de golpe el 1 de enero de 2027',
        'No hay una bajada gradual. Después, la electricidad que usas tú vale mucho más que la que viertes a la red.',
      ),
      (
        'Un contrato a precio fijo no suele mantener el balance neto',
        'A partir de 2027 pagas el impuesto sobre la energía y el IVA de toda la electricidad de la red, también con un contrato a precio fijo. Solo puede ser distinto si tu contrato promete el balance neto por escrito. Compruébalo en tu contrato.',
      ),
      (
        'A partir de 2027, usar tu electricidad vale unos 0,22⁠–⁠0,30\u00A0€ por kWh',
        'Verter a la red no da casi nada neto con la mayoría de los contratos a precio fijo: de 0 a 3 céntimos por kWh.',
      ),
      (
        'No apagues tus placas',
        'Con un contrato a precio fijo no te aporta nada. Solo sirve con una tarifa dinámica, cuando los precios son negativos.',
      ),
      (
        'Una batería doméstica no suele salir a cuenta (todavía)',
        'Suele durar unos 10 años, pero amortizarla puede llevar 15 años o más. No hay subvención.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'La red está más cargada de 16:00 a 21:00',
        'El Gobierno pide usar menos electricidad en esas horas. Las luces, el portátil, la tele y cocinar no son ningún problema.',
      ),
      (
        'Placas en tu tejado: normalmente sin permiso',
        'Las placas deben tener la misma inclinación que el tejado. A veces sí hace falta un permiso, por ejemplo si el plan local no lo permite. Tu ayuntamiento lo sabe.',
      ),
      (
        'Registra tus placas solares',
        'Es obligatorio por ley y se hace en energieleveren.nl. La distribuidora de la red necesita esa información.',
      ),
      (
        'Registra también tu batería doméstica',
        '¿Tu batería está conectada a la red y tiene una potencia de 0,8\u00A0kW o más? Entonces regístrala por tu cuenta en energieleveren.nl.',
      ),
      (
        'Placas solares en tu casa: 0\u00A0% de IVA',
        'La instalación tampoco paga IVA. Las placas con varias funciones, como las PVT, los colectores solares o las placas en ventanas, sí tienen un 21\u00A0% de IVA.',
      ),
      (
        'IVA por la energía vertida: normalmente nada que hacer',
        'Quien vierte electricidad a la red es oficialmente empresario a efectos del IVA. Sin número de IVA y con 15.000 vatios pico de placas como máximo, no tienes que hacer nada.',
      ),
      (
        'Mayo es el mes más soleado',
        'En mayo el sol brilla de media 223 horas en los Países Bajos, más que en cualquier otro mes.',
      ),
      (
        'En diciembre, diez veces menos sol que en junio',
        'A lo largo de un día entero, la radiación solar de diciembre es solo una décima parte de la de junio. Tus placas producen mucho menos en invierno.',
      ),
      (
        'En la costa oeste es donde más brilla el sol',
        'También en las islas Frisias occidentales. Con viento del mar, el agua fría hace que se formen menos cúmulos.',
      ),
      (
        'En verano el sol es más fuerte hacia la una y media',
        'No a mediodía: en los Países Bajos el sol está más alto hacia la una y media en verano. Es cuando más fuerte es.',
      ),
      (
        'En 2025 la electricidad tuvo precio negativo 581 horas',
        'Fue en la bolsa de electricidad, cerca del 7\u00A0% del año. La causa: más electricidad solar y eólica de la necesaria, en días de sol y viento de primavera y verano.',
      ),
      (
        'Lavavajillas: elige el programa eco',
        'Tarda más, pero gasta más de un 25\u00A0% menos de electricidad que el programa normal. Ponerlo siempre lleno en vez de a tres cuartos ahorra casi otro 20\u00A0%.',
      ),
    ],
    Country.be => const [
      (
        'Verter a la red da poco',
        'Solo recibes unos céntimos por cada kWh que viertes a la red. La electricidad de la red cuesta fácilmente 25 céntimos o más. Usar tu propia energía solar es lo que más ahorra.',
      ),
      (
        'Tarifa de capacidad: evita los picos altos',
        'Cada mes, tu distribuidora mide el cuarto de hora en que más electricidad tomas de la red. Pagas según la media de esos picos mensuales en 12 meses, como mínimo 2,5 kW. Enciende los electrodomésticos uno detrás de otro, no a la vez.',
      ),
      (
        'Horas de red baratas de 11:00 a 17:00',
        'Desde 2026, la tarifa día/noche tiene horas baratas cada día de 11:00 a 17:00, además de la noche. Coinciden con las horas de sol.',
      ),
      (
        'Instalaciones antiguas: contador que gira hacia atrás hasta 2030',
        'Las instalaciones de hasta 10\u00A0kW de antes de 2024 lo mantienen hasta finales de 2030, también con un contador digital. Para ellas, elegir el momento aporta poco por ahora. Las instalaciones más nuevas o más grandes no lo tienen.',
      ),
      (
        'Placas enchufables: quédate por debajo de 800 W',
        'Por debajo de 800 W y con un contador digital no tienes que declararlas. Con un contador antiguo debes avisar a Fluvius en un plazo de 30 días.',
      ),
      (
        'Sigue tu consumo en Mijn Fluvius',
        'Con un contador digital ves ahí, cada cuarto de hora, lo que tomas de la red y lo que viertes.',
      ),
      (
        'Bruselas: nuevas tarifas de red en 2028 y 2030',
        'Desde el 1 de enero de 2028 una parte de la tarifa de red depende de la potencia disponible en tu casa, no de cuándo usas la luz. Desde el 1 de enero de 2030 hay tres bloques: punta 17:00\u2060–\u206022:00, día 07:00\u2060–\u206017:00, noche 22:00\u2060–\u206007:00.',
      ),
      (
        'La tarifa nocturna exclusiva termina el 1 de enero de 2028',
        'Entonces termina del todo la tarifa nocturna exclusiva para el termo o la calefacción por acumulación, y también la señal que los enciende. Hasta entonces la red enciende ese termo: no necesita temporizador.',
      ),
      _weetje2,
      (
        'Secadora solo cuando estás en casa',
        'Lo aconsejan los bomberos. Ten un detector de humo que funcione.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Julio es el mes más soleado, no junio',
        'En junio los días son más largos, pero en julio el sol brilla más de media. Así lo mide el instituto meteorológico belga (KMI) en Uccle.',
      ),
      (
        'Contrato dinámico: un precio cada cuarto de hora',
        'Con un contrato dinámico, el precio de tu electricidad cambia cada cuarto de hora. Los precios de mañana se conocen un día antes. Necesitas un contador digital.',
      ),
      (
        'Termo con bomba de calor: agua caliente solar',
        'Un termo con bomba de calor gasta mucha menos electricidad que un termo eléctrico normal. Haz que caliente el agua cuando tus placas producen, hacia mediodía.',
      ),
      (
        'Verter a la red no cuenta para tu pico',
        'Para la tarifa de capacidad solo cuenta la electricidad que tomas de la red. Si tus placas vierten mucha electricidad, tu pico no sube.',
      ),
      (
        'Tarifas de red 2027: unos 498\u00A0€ al año',
        'En 2027 un hogar medio de Flandes paga unos 498\u00A0€ en tarifas de red por la electricidad, IVA incluido. Son 35\u00A0€ más que en 2026.',
      ),
      (
        'Un contador digital para todos antes de julio de 2029',
        'A más tardar el 1\u00A0de julio de 2029, todos los contadores antiguos de Flandes deben cambiarse por uno digital.',
      ),
      (
        'El Stroomvoorspeller muestra el sol y el viento',
        'Esta web del gobierno flamenco calcula cada hora cuánta electricidad viene del sol y del viento, también por municipio. También hay una previsión para mañana.',
      ),
      (
        'Tarif Impact: tres precios al día',
        'Con un contador digital puedes pedir a tu comercializadora la tarif Impact. La red cuesta menos de 01:00 a 07:00 y de 11:00 a 17:00, y más de 17:00 a 22:00.',
      ),
      (
        'El fin de semana también tiene horas caras',
        'Desde 2026 el fin de semana ya no es todo barato con la tarifa día/noche. También el sábado y el domingo la luz cuesta más de 07:00 a 11:00 y de 17:00 a 22:00.',
      ),
      (
        'Contador digital: gratis y para todos a finales de 2029',
        'Cambiar un contador antiguo por uno digital es gratis. Antes del 31\u00A0de diciembre de 2029, todos los contadores de Valonia deberían ser digitales.',
      ),
      (
        'Bruselas: contador inteligente a petición, sin coste extra',
        'Cada hogar de Bruselas puede pedir a Sibelga que instale un contador inteligente sin coste extra. Solo pagas por una conexión nueva o un contador adicional.',
      ),
      (
        'Bruselas: todo el fin de semana es tarifa baja',
        'Con un contador día/noche en Bruselas pagas la tarifa baja de noche, todo el fin de semana y los festivos oficiales. La tarifa alta solo vale los días laborables durante el día.',
      ),
    ],
    Country.de => const [
      (
        'Usar tu propia electricidad es lo que más ahorra',
        'Las instalaciones pequeñas nuevas reciben unos 7,7 céntimos por kWh vertido a la red (2026). La electricidad de la red cuesta de media unos 37 céntimos. Cada kWh que usas tú vale, por tanto, mucho más.',
      ),
      (
        'Ley de picos solares: usa la electricidad a mediodía',
        'Desde el 25 de febrero de 2025, las instalaciones nuevas sin contador inteligente pueden verter a la red como máximo el 60 % de su potencia pico. Con un contador inteligente no se paga nada cuando los precios en bolsa son negativos.',
      ),
      (
        'Placas enchufables: lo que viertes no da casi nada',
        'Estas instalaciones de balcón pueden tener hasta 800 W de inversor y 2000 W de placas. Regístralas en el Marktstammdatenregister. La electricidad que va a la red casi nunca se paga.',
      ),
      _weetje1,
      (
        'Batería doméstica: haz cuentas primero',
        'Una batería no sale a cuenta en todos los hogares. Depende de lo que pagas por la luz, de lo que te pagan por verter y de tu consumo por la noche.',
      ),
      (
        'Secadora solo cuando hay alguien en casa',
        'Stiftung Warentest aconseja no dejar la secadora funcionando sin vigilancia, por ejemplo cuando no estás. Pon un detector de humo en la habitación donde está.',
      ),
      (
        'Cargador o bomba de calor: la red puede limitarlo',
        'La distribuidora puede limitar la potencia de cargadores, bombas de calor y baterías nuevos, pero nunca apagarlos. Una tarifa de red por horas solo existe con uno de estos aparatos y vale para todo el contador.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Sin IVA en placas solares y batería',
        'No pagas IVA por las placas solares en tu vivienda o cerca de ella. Lo mismo vale para el inversor, el montaje y una batería doméstica.',
      ),
      (
        'De alquiler o en un piso: puedes pedir un kit solar de balcón',
        'Un casero debe en principio permitir un kit solar de balcón; un aspecto distinto no basta para decir que no, decidió el Tribunal Federal de Justicia. En un piso en propiedad, los propietarios también deben permitirlo, pero deciden cómo.',
      ),
      (
        'Sin impuesto sobre la renta por tu electricidad solar',
        'Lo que ganan placas de hasta 30\u00A0kWp en una vivienda unifamiliar está libre del impuesto sobre la renta. También el pago por la electricidad que envías a la red.',
      ),
      (
        'Toda comercializadora debe ofrecer una tarifa dinámica',
        'Desde 2025, toda comercializadora de electricidad debe ofrecer una tarifa dinámica. Para ello necesitas un contador inteligente. Puedes pedirlo tú; un pago único de hasta 100\u00A0euros se considera razonable.',
      ),
      (
        'El precio de bolsa cambia cada cuarto de hora',
        'Desde octubre de 2025, la bolsa eléctrica fija un precio por cada cuarto de hora. Las ofertas para el día siguiente deben llegar antes de las 12:00, así que por la tarde se conocen los precios de mañana.',
      ),
      (
        '573 horas con precio negativo',
        'En 2025, el precio de bolsa de la electricidad fue negativo durante 573 horas, más que en 2024 (457 horas). Con una tarifa dinámica, esas horas son el momento más barato para lavar.',
      ),
      (
        'Mucho menos sol en invierno',
        'En junio y julio caen de media más de 160\u00A0kWh de luz solar al mes sobre cada metro cuadrado; en diciembre, menos de 20\u00A0kWh. Tus placas producen mucho menos en invierno.',
      ),
      (
        'Los días fríos y soleados son buenos para las placas',
        'Las placas solares rinden más cuando hace frío. Un día claro y frío da por eso bastante electricidad.',
      ),
      (
        'Un lavado corto no ahorra electricidad',
        'Un programa corto ahorra tiempo, no energía. La temperatura cuenta mucho más que la duración. Para la ropa normal, elige el programa Eco.',
      ),
      (
        'Lavavajillas: no enjuagues antes',
        'Un lavavajillas lleno en programa Eco gasta menos que fregar a mano. No enjuagues los platos antes, y menos con agua caliente.',
      ),
      (
        '2025: año récord de electricidad solar',
        'En 2025, el 16\u00A0% de la electricidad producida en Alemania vino de placas solares: 70,1\u00A0mil millones de kWh. Es lo máximo en un año entero desde que empezó el recuento en 2018.',
      ),
      (
        'Compartir tu electricidad solar',
        'Desde el 1 de junio de 2026, tu distribuidora debe permitir compartir la electricidad de tu instalación con otras personas de su zona de red (energy sharing). El resto de su electricidad la siguen comprando a una comercializadora.',
      ),
    ],
    Country.at => const [
      (
        'El autoconsumo suele valer más',
        'Muchas comercializadoras pagan solo unos 2⁠–⁠6 céntimos por kWh vertido (2026). OeMAG paga el precio de mercado, que se fija de nuevo cada mes. La electricidad de la red cuesta mucho más.',
      ),
      (
        'Instalaciones nuevas: vertido limitable al 70\u00A0%',
        'En instalaciones nuevas o ampliadas, la distribuidora puede limitar lo que viertes al 70\u00A0% de la potencia de las placas. Un hogar vierte así solo un 2\u00A0% menos al año. En los mediodías de sol, usa más en casa.',
      ),
      _weetje1,
      (
        'Batería doméstica: haz cuentas primero',
        'Una batería suele tardar muchos años en amortizarse. Algunos estados federados dan una ayuda, por ejemplo Burgenland. Haz las cuentas con tu propio consumo.',
      ),
      _weetje3,
      (
        'Verano: red más barata de 10:00 a 16:00',
        'Del 1 de abril al 30 de septiembre la tarifa de red por kWh es un 20\u00A0% más baja cada día de 10:00 a 16:00 (2026). Esta franja horaria vuelve en 2027. Necesitas un contador inteligente que mida tu consumo cada cuarto de hora.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Compartir energía solar sin crear una asociación',
        'Con la nueva ley eléctrica (ElWG) también puedes compartir energía solar mediante un contrato entre particulares (P2P). Ya no hace falta crear una asociación. El precio se acuerda entre las partes, incluso gratis.',
      ),
      (
        'Comunidad energética: menos cargas en la energía compartida',
        'En una comunidad de energía renovable (EEG) no pagas impuesto eléctrico ni aportación a las renovables por la energía compartida. En la zona local o regional, la tarifa de red también es más baja.',
      ),
      (
        'Un pico corto al encender no cuenta por sí solo',
        'Para el nuevo precio de tu pico más alto cuenta la media de un cuarto de hora entero. Unos minutos de mucha potencia al encender un aparato no encarecen por sí solos ese cuarto de hora.',
      ),
      (
        'Desde octubre de 2027: red más barata en noches de invierno',
        'Del 1 de octubre al 31 de marzo, la tarifa de red será más baja cada noche de 23:00 a 05:00, por primera vez en octubre de 2027. Tu distribuidora debe poder leer tu contador inteligente cada cuarto de hora.',
      ),
      (
        'Medición cuartohoraria: a menudo la activas tú',
        'Para la tarifa de red más barata en verano necesitas un contador inteligente que mida cada cuarto de hora. Normalmente puedes activarlo por tu cuenta en el portal de clientes.',
      ),
      (
        'Un contrato dinámico no conviene a todos',
        'Con un contrato dinámico el precio cambia cada hora o incluso cada cuarto de hora, y los precios se saben el día antes. Si usas la luz sobre todo temprano por la mañana y por la noche, según el ministerio una tarifa fija es probablemente mejor.',
      ),
      (
        'Tarifa social: 6 céntimos por kWh de energía',
        'Si estás exento de la tasa ORF (no como estudiante), pagas solo 6 céntimos por kWh por la energía, hasta 2.900 kWh al año. La red, los impuestos y los cargos se suman aparte.',
      ),
      (
        'Bomba de calor: hasta 5.000 € de ayuda en 2027',
        'Si cambias una calefacción de gasóleo, gas, carbón o acumuladores eléctricos por una bomba de calor, recibes hasta 5.000 € en 2027, mientras haya fondos. Pídela antes de encargar nada: el trabajo previo no cuenta.',
      ),
      (
        'El sol cambia mucho según la región',
        'En Neusiedl am See el sol brilla de media unas 2.100 horas al año; en Krimml, solo unas 1.360 horas. La energía solar que produces depende mucho de dónde vives.',
      ),
      (
        'Unos 11 GW de placas solares',
        'A finales de 2025 Austria tenía unos 11 GW de placas solares. Solo en 2025 se añadieron unos 1,8 GW.',
      ),
      (
        'Más coches eléctricos que de gasolina y diésel juntos',
        'En octubre de 2026 se matricularon en Austria 8.434 coches eléctricos nuevos. Por segundo mes seguido fueron más que los coches nuevos de gasolina y diésel juntos.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Placas enchufables: menos de 800 W',
        'Por debajo de 800 vatios no necesitas contrato de acceso a la red. Avisa a tu distribuidora dos semanas antes de ponerlas en marcha.',
      ),
      (
        'Desde 2027: contará tu cuarto de hora más alto',
        'Desde 2027 tu distribuidora cobra también según tu cuarto de hora más alto del mes. La fecha de inicio cambia según la zona de red. Como muy tarde el 1 de julio de 2028 vale para todos. Pon los aparatos grandes uno tras otro: así el pico se mantiene bajo.',
      ),
    ],
    Country.ch => const [
      (
        'Usar tu propia electricidad da unos 15⁠–⁠20 Rp más por kWh que verterla',
        'En 2026 la electricidad de la red cuesta unos 27,7 Rp por kWh (mediana). La electricidad solar vertida da 6⁠–⁠13 Rp, según tu comercializadora.',
      ),
      (
        'Usar tu propia electricidad es lo que más ahorra',
        'Desde el 1 de enero de 2027 la electricidad de la red cuesta unos 26,5 Rp por kWh (mediana). La que viertes da mucho menos, así que usarla tú ahorra más.',
      ),
      (
        "Muchas distribuidoras: vertido máximo del 70\u00A0%",
        "Muchas distribuidoras (como CKW y WWZ) dejan que las instalaciones nuevas y las que tienen un inversor nuevo viertan como máximo el 70\u00A0% de la potencia de las placas. Desde el 1 de enero de 2026, la ley les permite recortar así como mucho un 3\u00A0% de la producción anual. En los mediodías de sol, usa más en casa.",
      ),
      (
        'Desde 2027, lo vertido puede pagarse a precio de mercado',
        'A partir del 1 de enero de 2027, tu comercializadora puede pagar el precio del momento en que viertes. A mediodía con buen tiempo, ese precio suele ser bajo. Las instalaciones pequeñas mantienen un mínimo legal.',
      ),
      (
        'Revisa tu tarifa de noche y de mediodía',
        'Muchas comercializadoras quitan la tarifa nocturna barata. Algunas abaratan ahora el mediodía. Mira tu hoja de tarifas antes de poner aparatos por la noche.',
      ),
      (
        'Placas enchufables: hasta 600 W',
        'Las pequeñas instalaciones solares enchufables están permitidas hasta 600 vatios. Avisa a tu distribuidora antes de ponerlas en marcha.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Compartir la solar con los vecinos: 40\u00A0% menos de red",
        "Desde el 1 de enero de 2026 puedes formar con vecinos de la misma zona de red una comunidad eléctrica local (LEG). Por la electricidad solar compartida pagas un 40\u00A0% menos de tarifa de red, o un 20\u00A0% si debe pasar por un transformador.",
      ),
      (
        "Instalaciones pequeñas: al menos 6 Rp por kWh",
        "Las instalaciones de menos de 30 kW reciben por ley al menos 6 Rp por kWh por la electricidad solar vertida. Si el precio de mercado es más bajo, tu distribuidora paga la diferencia cada trimestre.",
      ),
      (
        "Placas muy inclinadas: un bono",
        "¿Tus placas tienen al menos 75 grados de inclinación, como en una fachada? Pronovo añade entonces un bono a la subvención única: 400 CHF por kW si están integradas en la fachada, 200 CHF por kW si están montadas en ella.",
      ),
      (
        "Subvención única desde 2 kW",
        "La subvención única de Pronovo es solo para instalaciones de al menos 2 kW en un lugar fijo. Una pequeña placa enchufable no tiene derecho.",
      ),
      (
        "2027: energía y red cuestan casi lo mismo",
        "En 2027 un hogar típico paga unos 11,35 Rp por kWh por la energía y 10,94 Rp por la red (mediana). La tarifa de tu municipio está en strompreis.elcom.admin.ch.",
      ),
      (
        "Ya se permiten tarifas de red dinámicas",
        "Desde 2026 tu distribuidora puede cobrar una tarifa de red dinámica que premia el consumo cuando la red está tranquila. Si es su tarifa estándar, también debe ofrecer una tarifa sin parte dinámica.",
      ),
      (
        "Lavadora: cerca del 10\u00A0% de tu electricidad",
        "Una lavadora usa de media cerca del 10\u00A0% de la electricidad de un hogar. Elige el programa eco a 20\u2060–\u206030 grados: tarda más, pero el programa corto usa mucha más electricidad y agua.",
      ),
      (
        "El lavavajillas gana a fregar a mano",
        "Un lavavajillas moderno usa la mitad de agua y una cuarta parte menos de electricidad que fregar a mano la misma vajilla. Ponlo solo cuando esté lleno y no la enjuagues antes.",
      ),
      (
        "La solar cubre casi el 14\u00A0% del consumo",
        "En 2025 las placas solares de Suiza produjeron 7948 GWh. Es el 13,7\u00A0% de toda la electricidad que consumió el país ese año.",
      ),
      (
        "En abril la solar valía solo 2,3 Rp",
        "En abril de 2026 la electricidad solar valía de media solo 2,3 Rp por kWh en el mercado (sin IVA). La electricidad de la red cuesta más de diez veces más. En primavera usarla tú compensa aún más.",
      ),
      (
        "Mira cuánto sol recibe tu tejado",
        "En sonnendach.ch el Gobierno federal muestra para cada tejado cuánta electricidad y calor puede producir. También hay una versión para fachadas.",
      ),
      (
        "Un coche está parado 23 horas al día",
        "Según EnergieSchweiz, un coche está parado de media 23 horas al día. Así que a menudo hay tiempo para cargar un coche eléctrico cuando brilla el sol.",
      ),
    ],
    Country.li => const [
      (
        'Pregunta cuánto te pagan por lo que viertes',
        'Compara lo que recibes por la electricidad vertida con lo que pagas por la luz. Si la electricidad de la red cuesta más, usarla tú es lo que más ahorra.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'Desde 2027: cuenta tu cuarto de hora más alto',
        'Desde el 1 de enero de 2027, con Liechtensteinische Kraftwerke (LKW) pagas también por el cuarto de hora del mes en que usas más electricidad a la vez: 2,10 CHF por kW. De 17:00 a 22:00 cada kWh cuesta 2,10 Rp más.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Excedentes: el precio de bolsa de cada cuarto de hora',
        'Con la compensación a precio de mercado de LKW, la electricidad que viertes recibe el precio de bolsa de cada cuarto de hora, pero nunca menos de cero. Las tardes soleadas ese precio suele ser bajo: entonces usarla tú compensa más.',
      ),
      (
        '303 horas con un precio bajo cero',
        'En 2025 el precio en la bolsa eléctrica estuvo bajo cero durante 303 horas. Con tantas placas solares, pasa cada vez más. El más bajo fue el 11 de mayo entre las 13:00 y las 14:00.',
      ),
      (
        'La red cuesta menos en verano',
        'En 2027 la red de LKW cuesta 6,70 Rp por kWh del 1 de abril al 30 de septiembre. De octubre a marzo son 8,80 Rp por kWh (sin IVA).',
      ),
      (
        'LKWfree: desde 2027, un precio por cuarto de hora',
        'Desde 2027 la tarifa dinámica LKWfree sigue el precio de bolsa de cada cuarto de hora, más 1,40 Rp por kWh. Los precios de mañana los ves un día antes.',
      ),
      (
        '¿Otra tarifa? Solo el 1 de enero o el 1 de julio',
        'Con LKW solo puedes cambiar de tarifa el 1 de enero o el 1 de julio. Avisa con dos meses de antelación: para el 1 de julio, a más tardar a finales de abril.',
      ),
      (
        'Placas solares: 650 CHF por kWp del Estado',
        'En un tejado existente el Estado da 650 CHF por kWp, o sea 6500 CHF por 10 kWp. El municipio suele añadir hasta la misma cantidad. Pregunta en tu municipio.',
      ),
      (
        '¿Ayuda? Primero la aprobación, luego empezar',
        'Empieza con las placas solares o la bomba de calor solo cuando la ayuda esté aprobada. Si empiezas antes, pierdes el derecho a la ayuda.',
      ),
      (
        'Termo con bomba de calor: 750 CHF de ayuda',
        'Para un termo con bomba de calor para agua caliente, el Estado da 750 CHF. Se subvenciona un solo termo por vivienda.',
      ),
      (
        'Uno de cada tres edificios produce energía solar',
        'A finales de 2025 Liechtenstein tenía 3852 instalaciones solares, con 87,1 MWp en total. Así, alrededor de un tercio de los edificios produce su propia electricidad solar.',
      ),
      (
        'Lava a 20 grados',
        'La ropa poco sucia queda bien limpia a 20 grados, dice LKW. Eso ahorra hasta un 70\u00A0% de energía frente a un lavado a 60 grados.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Placas enchufables: hasta 600 W',
        'Las pequeñas instalaciones solares enchufables están permitidas hasta 600 vatios. Registra la tuya en LKW. LKW adapta tu contador gratis.',
      ),
    ],
    Country.lu => const [
      (
        '¿Verter a la red o usarla tú?',
        'Mira lo que recibes por la electricidad vertida y compáralo con lo que pagas por la luz. Si la electricidad de la red cuesta más, usarla tú es lo que más rinde.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Pago fijo para instalaciones que empiezan en 2027',
        'Si tu instalación de hasta 10 kWp empieza a verter a la red en 2027, el pago fijo es de 0,1293 euros por kWh. De 10 a 30 kWp es de 0,1215 euros.',
      ),
      (
        'Klimabonus o pago fijo',
        'Si recibes el Klimabonus para placas solares nuevas, renuncias a un pago fijo por la electricidad que viertes a la red. El excedente sí puedes venderlo a precio de mercado.',
      ),
      (
        'Klimabonus descontado en la factura',
        'Desde el 1 de enero de 2027, el Klimabonus para placas solares nuevas, con o sin batería, puede descontarse directamente de la factura. La empresa debe darte el importe entero como descuento.',
      ),
      (
        'Batería doméstica: hasta 2.250 euros de Klimabonus',
        'Por una batería doméstica junto a tus placas solares recibes el Klimabonus. Debe tener al menos 2 kWh; desde 9 kWh recibes el máximo de 2.250 euros.',
      ),
      (
        'Bomba de calor: más Klimabonus hasta fin de junio de 2027',
        'Si encargas una bomba de calor para una vivienda existente a más tardar el 30 de junio de 2027, el Klimabonus es mayor. La factura debe emitirse a más tardar el 31 de diciembre de 2028.',
      ),
      (
        'Tu contador inteligente mide cada cuarto de hora',
        'El contador Smarty de Creos guarda tu consumo de electricidad cada cuarto de hora. Tiene una toma para una pantalla aparte o un sistema de casa inteligente.',
      ),
      (
        'Julio: seis veces más sol que diciembre',
        'Según MeteoLux, en julio el sol brilla de media unas seis veces más tiempo que en diciembre. Así que tus placas producen mucho menos en invierno.',
      ),
      (
        'El sol es la mayor fuente de electricidad',
        'En 2025, el 34\u00A0% de la electricidad producida en Luxemburgo vino del sol. Por primera vez, la solar superó a la eólica.',
      ),
      (
        '¿Instalación antigua? Pasa gratis al autoconsumo',
        '¿Tu instalación antigua vierte toda la electricidad a la red? Puedes pasar a usarla en casa sin costes extra. Para ello, contacta con tu distribuidora.',
      ),
      (
        'Secadora: elige «listo para planchar»',
        'El programa «listo para planchar» gasta menos energía que «listo para guardar». Aún mejor: tiende la ropa fuera y centrifúgala bien antes.',
      ),
      (
        'Ayuda al precio de la luz también en 2027',
        'El Gobierno ha acordado seguir pagando 4 céntimos por kWh (IVA incluido) de tu precio de la electricidad en 2027. Vale para hogares que consumen menos de 25.000 kWh al año.',
      ),
      (
        'Costes de red: vigila tu potencia',
        'Desde el 1 de enero de 2025 cada hogar tiene una potencia de referencia. Si usas más electricidad a la vez, esa parte de más cuesta más por kWh. Para la mayoría de los hogares, por ahora cambia poco. Ayuda poner los aparatos uno tras otro.',
      ),
    ],
    Country.gb => const [
      (
        'Usar tu energía solar vale más que exportarla',
        'Cada unidad (kWh) que usas tú ahorra unos 33p con el tope de precios (price cap) de enero a marzo de 2027. La mayoría de las tarifas de exportación pagan entre 3p y 15p por unidad.',
      ),
      (
        'Mira lo que paga tu tarifa de exportación',
        'Las grandes comercializadoras deben pagarte más de 0p por unidad exportada. Algunas pagan solo unos 3p; las tarifas para sus propios clientes pagan a menudo de 12p a 15p. Tu comercializadora para exportar no tiene por qué ser la misma que te vende la luz.',
      ),
      (
        '¿Antigua Feed-in Tariff? Cada unidad que usas cuenta',
        'Con una Feed-in Tariff antigua y sin contador de exportación, lo exportado suele contarse como la mitad de lo que producen tus placas. Consumir más en casa no reduce ese pago.',
      ),
      (
        'Los kits solares enchufables están permitidos desde el 27 de agosto de 2026',
        'En Inglaterra, Escocia y Gales puedes usar un kit solar enchufable homologado de hasta 800 W por vivienda. Compra un kit completo. En Irlanda del Norte aún no está permitido.',
      ),
      (
        'Sin IVA en la electricidad hasta el 31 de marzo de 2027',
        'No hay IVA en la electricidad de las viviendas del 1 de octubre de 2026 al 31 de marzo de 2027. Las placas solares y baterías que pone un instalador también tienen un 0 % de IVA hasta entonces.',
      ),
      (
        'Irlanda del Norte: usar tu electricidad es lo que más ahorra',
        'Power NI cobra unos 34p por unidad con IVA desde julio de 2026. Por lo exportado paga 11,88p por unidad del 1 de octubre de 2026 al 30 de septiembre de 2027, una vez al año.',
      ),
      (
        'Coche eléctrico: el cargador puede empezar más tarde',
        'Los cargadores nuevos de casa evitan por defecto las horas de más demanda en días laborables. Puedes cambiarlo. También pueden empezar hasta media hora más tarde de lo fijado. La carga puede empezar después de la hora mostrada.',
      ),
      (
        'Secadora solo cuando hay alguien en casa',
        'Los bomberos de Cornualles aconsejan no dejar nunca la lavadora ni la secadora funcionando de noche o sin vigilancia. Los bomberos de Londres aconsejan limpiar el filtro de la secadora después de cada ciclo.',
      ),
      (
        '¿Secadora con bomba de calor? Mira si la retiran',
        'Los bomberos de Londres piden dejar de usar ciertas secadoras con bomba de calor de Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona y Montpellier. Revisa la tuya y haz que la modifiquen.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: las horas baratas suelen ser de noche',
        'Con Economy 7 tienes siete horas más baratas cada noche, normalmente de 00:00 a 07:00. Las horas exactas dependen de tu comercializadora y de tu contador. Mira tu factura.',
      ),
      (
        'La luz es más cara al caer la tarde',
        'En el mercado mayorista, la electricidad suele ser más cara en el pico de la tarde-noche y más barata de madrugada. Ofgem señala de 16:00 a 19:00 como el pico de la tarde.',
      ),
      (
        'Cobra por usar menos luz en horas punta',
        'Con el Demand Flexibility Service de NESO, que gestiona el sistema eléctrico, tu comercializadora puede premiarte si usas menos electricidad en horas punta. Necesitas un contador inteligente. Saltarte una vez no cuesta nada.',
      ),
      (
        '¿Es limpia tu luz? Mira días antes',
        'NESO prevé lo limpia que será la electricidad en cada región de Gran Bretaña, con más de cuatro días de antelación, en carbonintensity.org.uk. Pon tus aparatos cuando la luz sea más limpia.',
      ),
      (
        'Inicio diferido: como mucho un día antes',
        'Por ley, el inicio diferido de una lavadora, lavadora-secadora o lavavajillas nuevo no puede fijarse con más de un día de antelación. Así que prográmalo como muy pronto el día antes de las horas de sol.',
      ),
      (
        'Placas solares enchufables en Inglaterra: no sobre madera',
        'Sin licencia de obras, un kit solar enchufable en Inglaterra no puede fijarse a una pared, balcón, valla o puerta de madera, ni a un revestimiento de madera. Elige un sitio que no sea de madera.',
      ),
      (
        'Sin impuesto sobre la renta por la electricidad solar que vendes',
        'No pagas impuesto sobre la renta por la electricidad que vendes de las placas de tu casa. Condición: no tener previsto producir mucho más de lo que consume tu casa.',
      ),
      (
        'Shetland: mayo tiene más sol que junio',
        'En Lerwick, en las Shetland, el sol brilla de media unas 192 horas en mayo, más que en junio (148 horas). En diciembre son solo unas 21 horas.',
      ),
      (
        'Irlanda del Norte: Economy 7 sigue el cambio de hora',
        'En Power NI, las siete horas baratas van de 01:00 a 08:00 en horario de invierno y de 02:00 a 09:00 en horario de verano. Se mueven cuando cambia la hora.',
      ),
      (
        'Irlanda del Norte: mayo es el mes más soleado',
        'En Irlanda del Norte el sol brilla más en mayo y menos en diciembre. Julio y agosto suelen tener menos sol de lo que piensas, con más nubes y viento del oeste.',
      ),
    ],
    Country.fr => const [
      (
        'Tu energía solar vale unos 0,19 € por kWh',
        'La electricidad de la red cuesta unos 0,20 € por kWh (tarifa Bleu Base desde el 1 de agosto de 2026). Las instalaciones nuevas (desde el 5 de junio de 2026) solo reciben 0,011 € por kWh vertido a la red.',
      ),
      (
        'Se acabó la prima solar para las instalaciones nuevas',
        'Desde el 5 de junio de 2026, las instalaciones nuevas ya no reciben la «prime à l’autoconsommation», y la compra del excedente ha bajado a 0,011 € por kWh. Los contratos antiguos mantienen su tarifa durante 20 años.',
      ),
      (
        'Las horas valle pasan en parte a la tarde',
        'Enedis pasa una parte de las horas valle (heures creuses) a la tarde, según la estación. Mira tu factura: quizá han cambiado tus horarios.',
      ),
      (
        'Kit solar enchufable: decláralo primero a Enedis',
        'Un kit solar «plug and play» debe declararse a Enedis con el convenio CACSI, que es gratuito. La electricidad que vierte a la red no se paga. Así que pon tus aparatos mientras el kit produce.',
      ),
      (
        'Tempo: guarda el sol para los días rojos',
        'Con la opción Tempo, la electricidad en horas punta cuesta más de 0,70 € por kWh durante los 22 días rojos. Un día rojo, pon tus aparatos con energía solar o espera a un día azul.',
      ),
      (
        'Secadora solo cuando estás en casa',
        'Un bombero aconseja no poner la secadora mientras estás fuera o duermes. Limpia el filtro de pelusas después de cada uso. Toda vivienda debe tener un detector de humo.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        '¿Placas en el tejado? Primero, al ayuntamiento',
        'Para poner placas solares en un tejado, primero presentas una «déclaration préalable» en la mairie. Con el expediente completo, el ayuntamiento tiene 1 mes para responder. Sin respuesta a tiempo, suele ser un sí.',
      ),
      (
        'IVA del 5,5\u00A0% en instalaciones solares pequeñas',
        'Las placas de hasta 9 kW en una vivienda tienen un IVA del 5,5\u00A0% en lugar del 20\u00A0%. El instalador debe estar certificado y la electricidad debe usarse allí. Una batería no está incluida.',
      ),
      (
        'Hasta 3 kWp: sin impuestos por la electricidad vendida',
        'El dinero por la electricidad de una instalación de hasta 3 kWp está libre de impuesto sobre la renta y cargas sociales. Vale para vender todo o solo el excedente, si la instalación no es para tu trabajo.',
      ),
      (
        'Tempo: el color de mañana a las 10:30',
        'Cada día a las 10:30, RTE publica el color Tempo del día siguiente. Así sabes a tiempo si conviene poner la lavadora hoy o mañana.',
      ),
      (
        'El 24 y el 31 de diciembre nunca son rojos',
        'Desde el 1 de noviembre de 2026, el 24 y el 31 de diciembre ya no pueden ser días Tempo rojos. Sí pueden ser azules o blancos.',
      ),
      (
        'Siempre al menos 5 horas baratas por la noche',
        'Aunque haya horas baratas por la tarde, mantienes al menos 5 horas baratas seguidas por la noche, entre las 23:00 y las 07:00.',
      ),
      (
        '¿Termo con temporizador? Cámbialo tú',
        'Un termo conectado al contador sigue solo las nuevas horas baratas. Si usas un temporizador manual, acuérdate de cambiarlo cuando cambien tus horas.',
      ),
      (
        'La tarifa regulada cambia en febrero y agosto',
        'La tarifa Bleu cambia dos veces al año, en febrero y en agosto. Comprueba entonces si desplazar el consumo sigue ahorrando lo mismo.',
      ),
      (
        'A mediodía la electricidad a veces cuesta menos que nada',
        'En 2025, el precio mayorista fue negativo durante 513 horas, sobre todo a mediodía de abril a agosto. Con un precio fijo no lo ves en tu factura.',
      ),
      (
        'El sur tiene casi el doble de sol',
        'Brest y Rouen tienen unas 1.500 horas de sol al año, Marsella unas 2.800. Cuanto más al sur vives, más electricidad producen tus placas.',
      ),
      (
        'EcoWatt: el parte del tiempo de la electricidad',
        'EcoWatt, de RTE y ADEME, muestra lo cargada que está la red. Verde: sin alerta. Naranja: la red está justa. Rojo: muy justa, y habrá cortes si no baja el consumo.',
      ),
      (
        'Batería en casa: rara vez rentable en Francia',
        'Según photovoltaique.info, una batería para tu propia electricidad solar rara vez es rentable en Francia, porque cuesta mucho. Mejor pon tus aparatos cuando brilla el sol.',
      ),
    ],
    Country.dk => const [
      (
        'Mejor usar tu energía solar que venderla',
        'Lo que sobra se paga al precio de mercado hora a hora, a menudo solo unos 20 øre por kWh hacia mediodía en primavera. Comprar electricidad cuesta mucho más, porque se suman las tarifas de red y el IVA.',
      ),
      (
        'En invierno, evita la franja de 17:00 a 21:00',
        'Del 1 de octubre al 31 de marzo, la mayoría de las distribuidoras aplican su tarifa más alta de 17:00 a 21:00. En Radius, en el invierno 2026\u2060–\u206027, son unos 100 øre por kWh, frente a unos 11 øre de noche.',
      ),
      (
        'El impuesto sobre la electricidad es casi cero en 2026 y 2027',
        'El elafgift es de alrededor de 1 øre por kWh del 1 de enero de 2026 al 31 de diciembre de 2027. Antes era de unos 90 øre. La electricidad es más barata, así que pasar el consumo a las horas de sol ahorra algo menos.',
      ),
      (
        'Placas enchufables: no en un enchufe normal',
        'En Dinamarca, las placas solares no se pueden conectar con una clavija a un enchufe normal. Las placas de balcón solo están permitidas si un electricista autorizado las conecta como una instalación normal.',
      ),
      (
        'Secadora: detector de humo y filtro limpio',
        'Según Bolius, un detector de humo que funcione puede salvar vidas en un incendio: pruébalo con regularidad. Limpia el filtro de pelusas de la secadora después de cada ciclo.',
      ),
      (
        'La tarifa de red cambia a lo largo del día',
        'Según Forbrugerrådet Tænk, la tarifa de red cambia a lo largo del día, con precio fijo o variable. En invierno suele ser más alta de 17:00 a 21:00. Pasa lo que puedas a las horas más baratas.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'No apagues el congelador en horas caras',
        'La agencia danesa de energía lo dice: no apagues el congelador para ahorrar unas coronas. Los alimentos duran menos, y después el congelador gasta más electricidad para volver a enfriar.',
      ),
      (
        'Un programa eco largo gasta menos',
        'Un programa corto de lavavajillas gasta a menudo más energía que un programa eco largo, según Sparenergi. Elige eco y déjalo funcionar con calma mientras brilla el sol.',
      ),
      (
        'El inicio diferido casi no cuesta nada',
        'Una lavadora que espera su hora de inicio gasta solo unos pocos vatios, según Sparenergi. Empezar más tarde compensa incluso con precio fijo por kWh: transportar la electricidad cuesta menos de noche.',
      ),
      (
        'Más sol en torno al Kattegat y en Bornholm',
        'En Dinamarca el sol brilla de media unas 1669 horas al año (1991–2020). La región del Kattegat y Bornholm reciben más sol; el centro de Jutlandia, menos.',
      ),
      (
        'En junio, cinco veces más sol que en diciembre',
        'Normalmente el sol brilla unas 227 horas en junio y solo unas 43 horas en diciembre (DMI, 1991–2020). Por eso, en invierno las placas producen mucho menos.',
      ),
      (
        'Las placas funcionan también sin sol visible',
        'Dinamarca no es el país con más horas de sol. Aun así, la energía solar funciona bien allí, según la Energistyrelsen: el sol no tiene que verse para que las placas produzcan.',
      ),
      (
        'El primer parque eólico marino del mundo',
        'El primer parque eólico marino del mundo es danés: Vindeby, frente a Lolland, de 1991. Hoy más del 40\u00A0% de la electricidad danesa viene del viento.',
      ),
      (
        'Unas 175.000 instalaciones solares',
        'El 30 de septiembre de 2026 había en Dinamarca 175.455 instalaciones solares conectadas a la red, en total unos 5468\u00A0MW.',
      ),
      (
        'Uno de cada cuatro coches es eléctrico',
        'A finales de octubre de 2026 había en Dinamarca 741.200 coches eléctricos: el 24,9\u00A0% de todos los turismos. Casi 9 de cada 10 son de hogares.',
      ),
      (
        'Coche en un enchufe: como mucho 6\u00A0A',
        'Un enchufe danés normal solo aguanta 6\u00A0A durante mucho tiempo, dice Sikkerhedsstyrelsen. Mejor: un circuito de carga con su propio diferencial, instalado por un electricista autorizado (Bolius).',
      ),
      (
        'Deducción por instalar placas o bomba de calor',
        'La mano de obra para placas solares (también con batería) o una bomba de calor cuenta para el håndværkerfradrag: hasta 9200\u00A0kr. por persona en 2027 (9000\u00A0kr. en 2026). El material no cuenta, y no pagues en efectivo.',
      ),
      (
        'Vender electricidad solar: sin impuestos hasta 7000\u00A0kr.',
        'La electricidad de tus placas que usas en casa no paga impuestos. Si vendes por más de 7000\u00A0kr. al año, normalmente el 60\u00A0% de lo que pasa de esa cifra cuenta como ingreso (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Usar tu propia energía solar suele ser lo que más ahorra',
        'Mira lo que recibes por la electricidad que viertes y lo que pagas por la de la red. ¿Comprar cuesta más? Entonces usa tu propia electricidad cuando haya sol.',
      ),
      (
        'Las reglas cambian de un país a otro',
        'El balance neto, lo que te pagan por verter, las placas enchufables y las tarifas de red cambian de un país a otro, a veces de una región a otra. Pregunta a tu distribuidora o comercializadora qué se aplica en tu caso.',
      ),
      (
        'Placas enchufables: mira antes las reglas',
        'En algunos países puedes enchufar placas pequeñas a una toma de corriente. En otros, solo un electricista puede conectarlas.',
      ),
      (
        'Secadora: solo cuando estás en casa',
        'Pon la secadora solo si estás en casa y no duermes. Limpia el filtro de pelusas después de cada uso. Ten un detector de humo que funcione.',
      ),
      (
        'Aquí la previsión puede ser menos precisa',
        'Aquí la previsión viene de un modelo meteorológico, no de mediciones cercanas. Una nube puede llegar antes o después de lo que muestra el modelo. Mira también tú el cielo.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Hemisferio sur: verano hacia diciembre',
        '¿Vives al sur del ecuador? Allí el verano llega hacia diciembre y el invierno hacia junio. Los meses más soleados caen en torno a Año Nuevo.',
      ),
      (
        'En enero la Tierra está más cerca del sol',
        'Aun así, en el norte es invierno. Las estaciones se deben a la inclinación de la Tierra, no a su distancia al sol.',
      ),
      (
        'El mediodía solar se mueve durante el año',
        'El momento en que el sol está más alto se llama mediodía solar. Se desplaza a lo largo del año, así que no cae cada día a la misma hora del reloj.',
      ),
      (
        'A las placas solares les gusta el frío',
        'Las células solares suelen funcionar mejor a temperaturas bajas. Un día soleado y fresco es bueno para tus placas.',
      ),
      (
        'Lavadora: casi toda la energía calienta agua',
        'Alrededor del 90\u00A0% de la energía de una lavadora se usa para calentar agua. Un lavado más frío gasta mucha menos electricidad.',
      ),
      (
        'Lavavajillas: lleno y sin prelavar',
        'Un lavavajillas gasta más o menos la misma electricidad y agua medio lleno que lleno. Enjuagar antes añade agua y energía: basta con quitar los restos.',
      ),
      (
        'Secadora con bomba de calor: mucho menos consumo',
        'Una secadora con bomba de calor usa alrededor de un 70\u00A0% menos de energía que una secadora convencional.',
      ),
      (
        'La primera célula solar práctica es de 1954',
        'Investigadores de Bell Telephone en Estados Unidos crearon en 1954 la primera célula solar realmente útil. Tus placas parten de ahí.',
      ),
      (
        'En 2025 la solar superó a la eólica',
        'En 2025 las placas solares produjeron por primera vez en el mundo más electricidad que los aerogeneradores: 2778 TWh, un 30\u00A0% más que en 2024.',
      ),
      (
        'Casi en todas partes, de 3 a 5 kWh al día',
        'El 93\u00A0% de las personas vive en un país donde 1 kWp de placas da de media de 3 a 5 kWh al día. En los países soleados la producción suele variar poco durante el año.',
      ),
      (
        'España: todo el fin de semana es valle',
        'Con la tarifa española 2.0TD, sábado, domingo y festivos nacionales de fecha fija son horas valle todo el día. Entre semana, de 00:00 a 08:00 es hora valle, y la luz es más cara de 10:00 a 14:00 y de 18:00 a 22:00 (en Ceuta y Melilla, estas horas caras empiezan y terminan una hora más tarde).',
      ),
      (
        'Ontario: luz muy barata por la noche',
        'Con la tarifa Ultra-Low Overnight de Ontario (Canadá), la luz cuesta 3,7 centavos por kWh cada noche de 23:00 a 07:00. Entre semana de 16:00 a 21:00 cuesta 37,7 centavos. Precios en centavos canadienses, fijados por la OEB desde el 1 de noviembre de 2026.',
      ),
      (
        'Estados Unidos: ya no hay crédito fiscal solar',
        'En Estados Unidos, el crédito fiscal federal del 30\u00A0% no se aplica a placas solares ni baterías domésticas puestas en servicio después del 31 de diciembre de 2025.',
      ),
      (
        'Eclipse total de sol el 2 de agosto de 2027',
        'El 2 de agosto de 2027 el sol queda totalmente tapado hasta 6 minutos y 23 segundos, entre otros en Marruecos, España, Egipto y Arabia Saudí. Tus placas producirán mucho menos durante un rato.',
      ),
    ],
  };

  @override
  String get hulpMelding => '¿No llega la notificación?';
  @override
  String get hulpIntro =>
      'Android limita las apps que no abres desde hace un tiempo. '
      'Así sigues recibiendo tus notificaciones:';
  @override
  String get hulpAlleTelefoons => 'Todos los teléfonos';
  @override
  List<String> get hulpAlleStappen => const [
    'Abre SunMoment de vez en cuando: así la app sigue «activa» para Android.',
    'Ajustes → Aplicaciones → SunMoment → Batería → elige «Sin restricciones», o desactiva «Pausar actividad de la aplicación si no se usa».',
    'Comprueba que las notificaciones están activadas: Ajustes → Aplicaciones → SunMoment → Notificaciones.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Ajustes → Batería → Límites de uso en segundo plano → quita SunMoment de «Aplicaciones en suspensión» y de «Aplicaciones en suspensión profunda».',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Ajustes → Aplicaciones → SunMoment → Ahorro de batería → «Sin restricciones».',
    'Activa el «Inicio automático» para SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Ajustes → Batería → Ajustes avanzados → desactiva la optimización para SunMoment.',
    'Activa el «Inicio automático» para SunMoment.',
  ];
  @override
  String get hulpSlot =>
      '¿Sigue sin llegar la notificación? Abre la app: ahí ves siempre el plan más reciente.';
  @override
  String get grpPlaats => 'Lugar';
  @override
  String get grpDak => "Placas y batería";
  @override
  String get grpApparaten => 'Electrodomésticos';
  @override
  String get grpHulp => 'Ayuda e información';
  @override
  String get gekochtKort => 'Comprado';
  @override
  String get gratisHierKort => 'Gratis en este teléfono';
  @override
  String get gratisHier =>
      'Google Play no puede vender esta app en tu teléfono. Por eso aquí todo es gratis.';
  @override
  String get geenApparatenKort => 'Aún sin electrodomésticos';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Desactivadas'
          : [
              if (ochtend != null) 'por la mañana $ochtend',
              if (avond != null) 'por la noche $avond',
            ].join(' · ');
  @override
  String get nuLabel => 'ahora';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'sol',
        DayVerdict.wisselend => 'sol y nubes',
        DayVerdict.weinigZon => 'poco sol',
      };
  @override
  String get programmaDuurVraag =>
      '¿Cuánto dura el programa que sueles elegir? (sale en la pantalla)';
  @override
  String get programmaDuurEco =>
      'Un programa eco suele durar de 3 a 4\u00A0horas.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'Ya no queda hueco con sol ${isToday ? 'hoy' : 'mañana'} para: $names.';
  @override
  String get timerStapVraag =>
      "¿En qué pasos va el temporizador?";
  @override
  String timerStapHint(String uur) =>
      "¿Primero medias horas y luego horas enteras? Elige «$uur».";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Por encima de $grens el temporizador de esta máquina va de hora en hora. En los pasos, elige «$uur».";
  @override
  String timerMerkStapVan(String uren) =>
      "Esta máquina se ajusta en pasos de $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "El máximo varía según el modelo.";
  @override
  String get timerLetOpKop =>
      "¿La máquina hace otra cosa?";
  @override
  String get timerLetOpStart =>
      "¿No empieza la cuenta atrás? Mira si la puerta está bien cerrada y si has pulsado el botón de inicio.";
  @override
  String get timerLetOpMeteen =>
      "¿Empieza enseguida? El tiempo elegido es más corto que el programa. Elige más tiempo.";
  @override
  String get timerLetOpUit =>
      "¿La has apagado o se ha ido la luz? El temporizador suele borrarse. Ponlo de nuevo.";
  @override
  String get timerLetOpSlot =>
      "¿Los botones no responden? Puede que el bloqueo infantil esté activado. Suele quitarse manteniendo pulsado unos segundos el botón del candado.";
  @override
  String get timerLetOpWasmiddel =>
      "¿La ropa tiene que esperar mucho? Mejor detergente en polvo que líquido.";
  @override
  String get accuVeilig =>
      "Carga la batería de una bici, un patinete o una moto solo cuando haya alguien despierto en casa. Desenchúfala cuando esté llena.";
  @override
  String get voorbeeldAirco =>
      "Aire portátil";
  @override
  String get voorbeeldBroodbakmachine =>
      "Panificadora";
  @override
  String get voorbeeldStep =>
      "Patinete eléctrico";
  @override
  String get voorbeeldScooter =>
      "Moto eléctrica";
  @override
  String get voorbeeldSlowcooker =>
      "Olla lenta";
  @override
  String get voorbeeldWasDroog =>
      "Lavadora-secadora";
  @override
  String get timerMerkStopUit =>
      "¿Quieres cancelar? Apaga la máquina.";
  @override
  String get timerMerkStopNul =>
      "¿Quieres cancelar? Pulsa el botón del temporizador hasta que no aparezca ningún tiempo.";
  @override
  String get timerMerkStopPauze =>
      "¿Quieres cancelar? Pulsa primero inicio/pausa y luego pon el tiempo a cero.";
  @override
  String get timerMerkStopStart =>
      "¿Quieres cancelar? Mantén pulsado el botón de inicio unos segundos.";
  @override
  String get timerMerkStopTimer =>
      "¿Quieres cancelar? Mantén pulsado el botón del temporizador unos segundos.";
  @override
  String get timerMerkStopProgramma =>
      "¿Quieres cancelar? Elige otro programa.";
  @override
  String get timerMerkStopMeteen =>
      "Si después pulsas otra vez el botón del temporizador, el programa empieza enseguida.";
  @override
  String get timerMerkStroomWeg =>
      "¿Se fue la luz o se desenchufó? El temporizador se ha borrado. Ponlo de nuevo.";
  @override
  String get timerMerkStroomKlok =>
      "¿Se fue la luz? Pon otra vez en hora el reloj y el temporizador.";
  @override
  String get timerMerkStroomBlijft =>
      "El reloj sigue en marcha aunque se vaya la luz.";
  @override
  String get timerMerkGeenSchakelaar =>
      "No pongas un reloj programador ni otro interruptor entre el enchufe y esta máquina. El manual lo prohíbe.";
  @override
  String get timerMerkTeKort =>
      "¿El tiempo es más corto que el programa? Entonces empieza enseguida.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: con pasos de $stap en el temporizador no cabe en las horas de sol. Sí puedes encender el aparato a mano a ${_las(tijd)}.";
  @override
  String get timerMerkVensterStart =>
      "Eliges en el reloj solo una hora de inicio. Copia la de la app.";
  @override
  String get timerMerkVensterUren =>
      "Eliges en el reloj una hora de inicio y luego un número de horas. Cuenta las horas desde el inicio hasta el fin en la app.";
  @override
  String get timerMerkStopKnop =>
      "¿Quieres cancelar? Pulsa otra vez el botón del temporizador.";
  @override
  String get timerMerkSlotOpen =>
      "¿Está bloqueado el cargador? Entonces la carga no empieza. Desbloquéalo primero.";
  @override
  String get timerMerkLaadklep =>
      "Conecta el cable y bloquea el coche. Pulsa después, en menos de un minuto, el botón de la tapa de carga. Solo entonces el coche espera.";
  @override
  String get timerMerkVenster =>
      "Eliges en el reloj una hora de inicio y una de fin. Copia las de la app.";
  @override
  String get timerLetOpSchakelklok =>
      "No conectes la lavadora, la secadora ni el lavavajillas a un reloj programador o enchufe inteligente. Muchos fabricantes lo prohíben. Usa el temporizador de la propia máquina.";
  @override
  String timerMerkFout(String modellen) =>
      "¿Tienes la $modellen, fabricada de agosto a noviembre de 2024? Por un fallo puede empezar enseguida. El fabricante la repara gratis.";
  @override
  String get timerMerkStap10 =>
      "Esta máquina se ajusta en pasos de diez minutos.";
  @override
  String get timerMerkEenSchema =>
      "¿Tu cargador también tiene un horario? Activa solo uno; si no, puede que el coche no cargue.";
  @override
  String get apparaatRijstkoker =>
      "Arrocera";
  @override
  String get apparaatAirco =>
      "Aire acondicionado";
  @override
  String get timerMerkAlle =>
      "Todo";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h h';
    return h == 0 ? '½ h' : '$h½ h';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Queda $days día de prueba', other: 'Quedan $days días de prueba')
      : 'Tu prueba gratuita termina pronto';
  @override
  String get ongedaanMaken => 'Deshacer';
  @override
  String get apparatenKiezen => 'Elegir electrodomésticos';
  @override
  String get kiesMinstensEen => 'Elige al menos un electrodoméstico.';
  @override
  String get apparaatWeg => 'Aparato quitado.';
  @override
  String get naamNodig => 'Escribe primero un nombre';
  @override
  String get prijzenWissen => 'Borrar precios';
  @override
  String get ogBatterijPerDag => 'Batería por día';
  @override
  String get nachtMagWel => 'De noche está bien';
  @override
  String get faqNietGevonden => 'No se ha encontrado ninguna pregunta.';
  @override
  String get faqZoeken => 'Buscar en las preguntas';
  @override
  String get accuInvullen => 'Rellenar batería doméstica';
  @override
  String get feedbackEerstBericht => 'Escribe primero tu mensaje';
  @override
  String get widgetHandmatig =>
      '¿No funciona? Mantén pulsada la pantalla de inicio y elige Widgets → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'No antes de ${_las(tijd)}: la notificación de la noche es para mañana.';
  @override
  String get huisNietBijgewerkt =>
      'Aún no se ha actualizado. Inténtalo más tarde.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'No hay conexión a internet. El hogar se actualizará en cuanto vuelva a haber conexión.';
  @override
  String get aiSyncHalf =>
      'Ya ha llegado lo que hicieron los demás de tu hogar. Lo que hizo este teléfono se enviará la próxima vez.';
  @override
  String get aiWachttijdVoorbij =>
      'Ya ha pasado el tiempo de espera. Inténtalo ahora de nuevo.';
  @override
  String get aiNieuweCodeLater =>
      'Los demás teléfonos se enterarán en cuanto vuelva a haber conexión.';
  @override
  String get huisNuBijwerken => 'Actualizar';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Copia de seguridad automática';
  @override
  String get backupUitleg =>
      'La app guarda sola una copia de tus datos en una carpeta que tú eliges, por ejemplo Documentos o tu tarjeta SD. Lo hace cuando abres la app: una vez a la semana y, tras un cambio, como mucho una vez al día. Se guardan las 2 copias más recientes. Antes de que abras un archivo, la app también guarda allí una copia. Se queda hasta que la borres tú. No necesitas cuenta y la app no nos envía nada. ¿La carpeta está solo en este teléfono? Entonces pierdes la copia si pierdes el teléfono o se rompe. Por eso es mejor elegir tu tarjeta SD, o guardar los archivos de vez en cuando en otro sitio.';
  @override
  String backupMap(String map) => 'Carpeta: $map';
  @override
  String backupLaatste(String datum) => 'Última copia: $datum';
  @override
  String get backupNogGeen =>
      'Todavía no hay copia.';
  @override
  String get backupNu =>
      'Hacer una copia ahora';
  @override
  String get backupAndereMap =>
      'Elegir otra carpeta';
  @override
  String get backupGeenToegang =>
      'La app ya no puede acceder a la carpeta. Vuelve a elegirla.';
  @override
  String get backupMislukt =>
      'La última copia no salió bien. La app lo intentará más tarde.';
  @override
  String get backupNietNodig =>
      "Ahora no se ha hecho una copia de seguridad nueva. La última sigue en tu carpeta.";
  @override
  String get backupNuNiet =>
      "No se ha hecho ninguna copia de seguridad ahora. Vuelve a intentarlo más tarde.";
  @override
  String get backupTerugzetten =>
      '¿Restaurar? Toca «$verhuisOpenen» y elige el archivo más reciente de esa carpeta.';
  @override
  String get backupIphone =>
      'En tu iPhone o iPad, tus datos están en la copia de seguridad del propio dispositivo (iCloud o tu computadora u ordenador), si la tienes activada.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Hoy sí hay alguien en casa"
      : "Mañana sí hay alguien en casa";
  @override
  String nogEenWas(String van, String tot) =>
      "¿Tienes otra lavadora por poner? Ponla entre ${_las(van)} y ${_las(tot)} y también funcionará sobre todo con sol.";
  @override
  String nogTeKomen(String kwh) => "Quedan por llegar: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "También va bien: encender a ${_las(tijd)}";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => '¿Una traducción mejor? Avísanos';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Un kWh que usas tú vale unos $bedrag más que un kWh que viertes a la red.";
  @override
  String get regelWaardeSchatting =>
      "Es una estimación prudente. La calculamos nosotros con la fuente de abajo.";
  @override
  String regelTotEnMet(String datum) =>
      "Vale hasta el $datum incluido";
  @override
  String get regelAlleenOnderzoek =>
      "No encontramos una fuente oficial. Esto viene de nuestra propia investigación.";
  @override
  String get regelSalderenUitleg =>
      "Puedes restar la electricidad que viertes a la red de la que tomas de la red.";
  @override
  String get regelIedereenSaldeert =>
      "Aquí todos los que tienen placas solares tienen balance neto.";
  @override
  String get regelPiekKwartier =>
      "Una parte de tu coste de red depende del cuarto de hora con tu consumo más alto del mes. Muchos aparatos grandes a la vez la encarecen.";
  @override
  String get regelPiekVermogen =>
      "¿Usas a la vez más electricidad que tu potencia de referencia? Entonces esa parte de más cuesta más por kWh. Para la mayoría de los hogares, por ahora esto cambia poco.";
  @override
  String regelStekkerTot(int watts) =>
      "Un kit de placas enchufables puede entregar como máximo $watts vatios en total.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Solo para quien aún tiene el régimen antiguo: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Se acaba el balance neto";
  @override
  String get regelFeitSalderen =>
      "Ya no hay balance neto. Pagas el impuesto sobre la energía y el IVA de toda la electricidad que tomas de la red. La electricidad que viertes ya no se descuenta.";
  @override
  String get regelFeitMinimumTitel =>
      "Pago mínimo por la electricidad vertida";
  @override
  String get regelFeitMinimum =>
      "¿Tienes una sola comercializadora para consumir y verter, y una conexión normal de vivienda? Entonces por la electricidad vertida recibes al menos la mitad del precio que acordaste por la electricidad (sin impuesto a la energía ni IVA). Esta regla se aplica en 2027, 2028 y 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Costes de vertido";
  @override
  String get regelFeitKosten =>
      "¿Tu comercializadora te cobra costes por la electricidad que viertes a la red? Desde 2027 esos costes aparecen por kWh en tu factura. Tu contrato dice cómo los calcula tu comercializadora.";
  @override
  String get regelFeitBatterijTitel =>
      "Doble impuesto sobre la energía con batería";
  @override
  String get regelFeitBatterij =>
      "¿Tienes una batería doméstica? Desde 2027 tu comercializadora puede evitar que pagues dos veces el impuesto sobre la energía por la electricidad que guardas y luego viertes a la red. No está obligada a hacerlo. Pregunta a tu comercializadora.";
  @override
  String get regelFeitTijdTitel =>
      "Tarifa con precios por hora";
  @override
  String get regelFeitTijd =>
      "Las grandes comercializadoras deben ofrecerte una tarifa cuyo precio cambia según la hora del día si tienes un contador inteligente. Pídesela a tu comercializadora.";
  @override
  String get regelFeitOverschotTitel =>
      "Excedentes compensados cada mes";
  @override
  String get regelFeitOverschot =>
      "Con la compensación simplificada, la energía que viertes se compensa cada mes y nunca vale más que la energía que tomas de la red ese mes. Lo que sobra se pierde.";
  @override
  String get regelFeitNegatiefTitel =>
      "Sin pago con precios negativos";
  @override
  String get regelFeitNegatief =>
      "Las placas solares más recientes pueden no recibir pago por la energía vertida mientras el precio de mercado sea negativo. Usa tu propia energía solar en esos momentos, por ejemplo para la lavadora.";
  @override
  String get regelFeitExportgrensTitel =>
      "Como máximo un 60\u00A0% vertido";
  @override
  String get regelFeitExportgrens =>
      "Hasta que se instale un contador inteligente, las placas anteriores a 2027 con compensación fija por el vertido pueden estar limitadas a verter el 60\u00A0% de su potencia. Lo que pase de ahí se pierde: en los mediodías soleados, úsalo tú, por ejemplo para el coche, el termo o la batería.";
  @override
  String get regelFeitExportHelftTitel =>
      "Placas desde 2027: verter como máximo el 50\u00A0%";
  @override
  String get regelFeitExportHelft =>
      "Las placas que se pongan en marcha en 2027 o después pueden estar limitadas a verter el 50\u00A0% de su potencia hasta que haya un contador inteligente con caja de control. Desde 20\u00A0kWp, el límite puede seguir también después. Hasta 2\u00A0kWp no se aplica. En los mediodías soleados, usa tú el resto.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Peaje de red según la hora";
  @override
  String get regelFeitNettariefTijd =>
      "Con una bomba de calor, un cargador o una batería doméstica que la distribuidora puede controlar (§ 14a) y un contador inteligente, puedes elegir una tarifa de red que cambia según la hora. Tu distribuidora fija las horas cada año.";
  @override
  String get regelFeitExportVastTitel =>
      "Un poco más por los excedentes, durante nueve años";
  @override
  String get regelFeitExportVast =>
      "Los clientes de PG&E y SCE que soliciten conectar placas nuevas antes de finales de 2027 reciben durante nueve años créditos algo más altos por la electricidad que vierten.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "¿Problemas con tu comercializadora?";
  @override
  String regelFeitHulp(String naam) =>
      "Primero reclama a la empresa. ¿No hay solución? $naam te ayuda gratis.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "La ayuda para baterías en casa va bajando";
  @override
  String get regelFeitAccusubsidie =>
      "La ayuda del Estado para una batería en casa baja por etapas. Cuenta el día en que se instala la batería, no el día en que la encargas.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Sin impuestos por la luz que viertes";
  @override
  String get regelFeitBelastingvrij =>
      "No pagas impuesto sobre la renta por lo que recibes por la luz que viertes a la red desde casa, hasta un límite al año.";
  @override
  String get regelFeitKortingWegTitel =>
      "Se acabó la rebaja fiscal por verter";
  @override
  String get regelFeitKortingWeg =>
      "Por la luz que viertes desde 2026 ya no hay rebaja fiscal. Por eso, usar tu propia energía solar vale más que antes.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "El precio fijo termina a los 10 años";
  @override
  String get regelFeitTienJaarPrijs =>
      "Durante 10 años recibes un precio fijo por tu energía solar. Después, elige un nuevo comprador o usa más en casa. Sin un contrato nuevo no recibes nada.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "El sistema antiguo dura 10 años";
  @override
  String get regelFeitTienJaarOud =>
      "¿Tienes todavía el sistema antiguo, en el que la luz que viertes se resta de tu consumo? Termina 10 años después de que empezaran tus placas. Busca esa fecha. Después conviene usar la energía solar en casa.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Ayuda para placas solares en casa";
  @override
  String get regelFeitSubsidiePanelen =>
      "Puedes recibir una ayuda del Estado para poner placas solares en tu casa. Pídela en la web oficial, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Ahora sin IVA en placas y baterías";
  @override
  String get regelFeitGeenBtw =>
      "¿Vas a instalar placas solares o una batería en casa? Ahora no pagas IVA. Después será del 5\u00A0%. Si las compras sin instalación, sí pagas IVA.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Un extra por verter en horas punta";
  @override
  String get regelFeitPiekVergoeding =>
      "Las distribuidoras deben pagar por la luz que las casas vierten en horas punta. Pregunta a tu comercializadora qué horas son y cuánto recibes.";
  @override
  String get regelFeitUurprijsTitel =>
      "Elegir precios por hora";
  @override
  String get regelFeitUurprijs =>
      "¿Recibes todavía un precio mensual por la luz que viertes? Puedes pedir a tu comercializadora precios por hora. Así te pueden pagar una parte mayor del saldo que quede. No se puede volver al precio mensual.";
  @override
  String get regelFeitAftrekTitel =>
      "Deducción por placas solares de 2026";
  @override
  String get regelFeitAftrek =>
      "¿Instalaste y pagaste placas solares en casa en 2026? Puedes deducir una parte en el IRPF. Ponlo en la declaración de 2026 y guarda las facturas.";
  @override
  String get regelFeitDelenTitel =>
      "Compartir energía solar";
  @override
  String get regelFeitDelen =>
      "La energía solar que no usas la puedes compartir por la red con otras direcciones, por ejemplo de familiares o vecinos. Antes tienes que registrarlo. Las reglas están en la fuente.";
  @override
  String get regelFeitVerlooptTitel =>
      "Tu saldo caduca";
  @override
  String regelFeitVerloopt(int maanden) =>
      "El saldo por la luz que viertes vale $maanden meses. Después ya no se descuenta de tu recibo. Úsalo a tiempo.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Usa el saldo en otra casa";
  @override
  String get regelFeitAnderHuis =>
      "¿Te queda saldo por la luz que viertes? También puedes usarlo en otra casa a tu nombre, con la misma distribuidora o comercializadora. Pregunta por ello.";
  @override
  String get regelFeitPerMaandTitel =>
      "Se compensa mes a mes";
  @override
  String get regelFeitPerMaand =>
      "La luz que viertes solo se compensa con la que tomas de la red en el mismo mes. Por eso, en los meses de sol usa toda la que puedas en casa.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Registra tus placas solares";
  @override
  String get regelFeitAanmelden =>
      "Las placas solares conectadas a la red deben registrarse en Eskom o en tu municipio. ¿Recibes la luz directamente de Eskom? Entonces, por ahora, el registro es gratis para instalaciones de hasta 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "¿Quieres dinero por tu luz? Necesitas un contrato";
  @override
  String get regelFeitContract =>
      "Solo recibes dinero por la luz que viertes si tienes un contrato con un comprador. Sin contrato, tu luz va a la red gratis.";
  @override
  String get regelFeitHelftTitel =>
      "Vende hasta la mitad";
  @override
  String get regelFeitHelft =>
      "Normalmente puedes vender a la red hasta la mitad de la luz de tu tejado. Como hogar no tienes que registrar una empresa.";
  @override
  String get regelFeitKortingOverTitel =>
      "¿Te queda crédito fiscal de otros años?";
  @override
  String get regelFeitKortingOver =>
      "Ya no hay crédito fiscal federal para placas solares instaladas después de 2025. ¿Te queda parte de un crédito anterior? Puedes pasarla a tu próxima declaración.";
  @override
  String get regelFeitOudeDatumTitel =>
      "El sistema antiguo termina en una fecha fija";
  @override
  String get regelFeitOudeDatum =>
      "¿Tienes todavía el sistema antiguo, en el que la luz que viertes se resta de tu consumo? Termina para todo el mundo en la fecha que aparece aquí. Después conviene usar la energía solar en casa.";
  @override
  String get regelFeitMeldNaTitel =>
      "¿Placas solares nuevas? Regístralas";
  @override
  String regelFeitMeldNa(String naam) =>
      "Registra las placas solares nuevas: $naam. Si lo haces en las cuatro semanas después de ponerlas en marcha, llegas a tiempo.";
  @override
  String get regelNetbeheerderDno =>
      "en la distribuidora de tu zona (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Primero registrar, luego encender";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Registra las placas solares antes de que produzcan luz: $naam. A menudo lo hace la empresa instaladora. Pregúntalo.";
  @override
  String get regelFeitNulBtwTitel =>
      "Sin IVA en las placas solares de casa";
  @override
  String get regelFeitNulBtw =>
      "¿Vas a poner placas solares en tu casa? No pagas IVA por las placas ni por la instalación.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "¿Instalación pequeña? Sin impuesto sobre la renta";
  @override
  String get regelFeitKleinBelastingvrij =>
      "¿Vendes luz de las placas solares de tu propia casa? Con una instalación pequeña no pagas impuesto sobre la renta por eso. En la fuente verás hasta qué tamaño.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "El pago dura 20 años";
  @override
  String get regelFeitTwintigJaar =>
      "El pago legal por la luz que viertes dura 20 años. Mira cuándo termina el tuyo. Así puedes elegir otra opción a tiempo.";
  @override
  String get regelFeitUurMarktTitel =>
      "El pago sigue el precio del momento";
  @override
  String get regelFeitUurMarkt =>
      "¿No tienes otro acuerdo con tu distribuidora? Entonces el pago por la luz que viertes sigue el precio del mercado en ese momento. En las horas de sol puede ser bajo. Las instalaciones pequeñas conservan un pago mínimo.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Placas reducidas a distancia en una emergencia";
  @override
  String get regelFeitOpAfstand =>
      "Las placas solares nuevas deben poder reducirse o apagarse a distancia. Solo pasa en una emergencia de la red, como último recurso. A veces solo se aplica a partir de cierto tamaño.";
  @override
  String get regelFeitStopcontactTitel =>
      "Energía solar cuando se va la luz";
  @override
  String get regelFeitStopcontact =>
      "¿Se ha ido la luz? Muchas instalaciones solares tienen un modo de emergencia con su propio enchufe. Mira ya dónde está ese enchufe y cómo se activa ese modo.";
  @override
  String get regelFeitSteunTitel =>
      "Ayuda para placas solares en casa";
  @override
  String regelFeitSteun(String naam) =>
      "Hay una ayuda para poner placas solares en tu casa: $naam. Mira en la fuente si puedes recibirla. Hazlo antes de encargar nada.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Vista sencilla';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Muestra solo lo que tienes que hacer ahora, con letra grande.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Más contraste';
  @override
  String get meerContrastUitleg =>
      'Texto más oscuro y bordes más claros, aunque tu teléfono no lo pida.';
  @override
  String get planAlleTijden =>
      'Todas las horas y marcar';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Hora de inicio, botón y por qué', other: '$n aparatos · horas de inicio, botones y por qué');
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
      'Todavía no has indicado cómo pagas la electricidad. Por eso la app aún no da una hora. Mira tu factura: si tiene dos precios distintos por kWh, tienes horas más baratas.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      '¿Es correcto? En una batería suele poner Ah. $ah\u00A0Ah a $volt\u00A0V son $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Los bomberos de Cornualles desaconsejan dejar la lavadora o la secadora funcionando de noche. ¿Mejor no de noche?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Coche: carga de $from a $to a $amps\u00A0A por fase. Cargar despacio mantiene bajo tu pico más alto del mes.';
  @override
  String get ampMinVraag =>
      "¿Cuál es la intensidad de carga más baja de tu coche?";
  @override
  String get autoTraagVerlies =>
      'Cargar despacio pierde algo más de electricidad en el cargador del coche.';
  @override
  String get frTempoNoot =>
      'Tempo: la app aún no conoce el color del día. Cuenta cada día como un día azul. Los días rojos, tus horas caras cuestan mucho más.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Elige primero una respuesta.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Placas: $dak, $wp por placa'
      '${hoek == null ? '' : ', inclinación $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Las horas han cambiado.'
      '${clockChanged ? ' Ha cambiado la hora (horario de verano o invierno).' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Localidades encontradas: $n';
  @override
  String plaatsGekozen(String naam) => 'Elegida: $naam';
  @override
  String get verhuisdZelfdePlaats => '¿Te has mudado dentro de esta localidad?';
  @override
  String get helpGetallenFout =>
      'La app no puede leer los números ahora. Vuelve a intentarlo. ¿No funciona? Envíanos un mensaje normal.';
  @override
  String get checkGetallenFout => 'La app no puede leer los números ahora. Vuelve a intentarlo.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Horas según el reloj de $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Para los precios de la luz y las horas baratas de tu zona, y para el tiempo. Sin dirección, sin GPS: basta una localidad cercana.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Días de sol: cada día entre ${_las(van)} y ${_las(tot)}. Te avisamos si eso cambia.';
  @override
  String get nieuweTelefoonBackup =>
      'La copia de seguridad automática está desactivada en este teléfono.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen días con todo abierto. Después, el momento más soleado de hoy sigue gratis; por el resto pagas una sola vez, si quieres.";
  @override
  String get welkomAuto =>
      "También sirve para tu coche eléctrico.";
  @override
  String get boilerKlokSeizoenDal =>
      "Termo: muy poco sol estas semanas. Deja que caliente en tus horas baratas.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Termo: muy poco sol estas semanas. La hora no cambia tu factura.";
  @override
  String get boilerVoetDal =>
      "¿Poca agua caliente en invierno? Añade un segundo tramo en tus horas baratas. No pongas el termo por debajo de 60\u00A0°C.";
  @override
  String get boilerVoetEenPrijs =>
      "¿Poca agua caliente en invierno? Añade un segundo tramo. No pongas el termo por debajo de 60\u00A0°C.";
  @override
  String get anderBalkonVraag =>
      "¿También otro balcón?";
  @override
  String get anderBalkonJa =>
      "Sí, otro sitio";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Tu nuevo lugar: $name. ¿Tu kit solar de balcón está colocado de otra forma? Entonces la app borra la sombra, la potencia de tu inversor y la producción del año pasado. Lo que la app aprendió sobre tu kit solar de balcón también se borra. Tu registro y tu ahorro se quedan."
      : "Tu nuevo lugar: $name. ¿Otro tejado u otras placas? Entonces la app borra la sombra, la potencia de tu inversor y la producción del año pasado. Lo que la app aprendió sobre tus placas también se borra. Tu registro y tu ahorro se quedan.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'menos de $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => '¿Tienes una copia de seguridad? Restáurala.';
  @override
  String get onleesbaarBackupKnop => 'Restaurar tu copia de seguridad';
  @override
  String allesWissenBackupMap(String map) =>
      'Tus copias de seguridad en la carpeta «$map» se quedan ahí. Puedes borrarlas tú.';
  @override
  String get toegankelijkheid => 'Accesibilidad';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam ha creado un código nuevo. Pide a $naam el código nuevo e introdúcelo abajo.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Alguien de tu hogar ha creado un código nuevo. Pide el código nuevo e introdúcelo.'
      : '$naam ha creado un código nuevo. Pide a $naam el código nuevo e introdúcelo.';
  @override
  String get huisNieuweCodeTitel => 'Código nuevo para conectar';
  @override
  String get huisCodeInvullen => 'Introducir código';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'No volver a mostrar';
  @override
  String get tegelLabel => '¿Cuándo encender?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Junto a la máquina';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam: empieza hacia ${_las(aan)}, termina hacia ${_las(klaar)}";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Para esta época del año, hoy es un buen día.';
  @override
  String get maandZonMinder =>
      'Hubo menos sol de lo normal para esta época del año. Fue por el tiempo, no por ti.';
  @override
  String get maandZonMeer =>
      'Hubo más sol de lo normal para esta época del año.';
  @override
  String get maandZonGewoon =>
      'Hubo más o menos el sol normal para esta época del año.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "La hora importa poco: encender entre ${_las(van)} y ${_las(tot)}";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: la hora importa poco, encender entre ${_las(van)} y ${_las(tot)}";
  @override
  String get heelGoedMoment => "Muy buen momento";
  @override
  String get goedMoment => "Buen momento";
  @override
  String get prijsVastZonSchatting =>
      "Los precios de mañana ya son fijos. Cuánto sol habrá es todavía una estimación.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Última copia: ${datumEind(datum)} Comprobada: el archivo se puede leer.';
  @override
  String get backupNietLeesbaar =>
      'La nueva copia no se pudo volver a leer bien. Tus copias anteriores se quedan. La app lo intentará más tarde.';
  @override
  String verhuisInhoud(int beurten) =>
      'Entradas en el registro de este archivo: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Todo lo que revisó la app';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Aún no se ha descargado la previsión.'
      : 'Previsión descargada por última vez: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'La app supone:';
  @override
  String aannameChipHoek(int hoek) =>
      'inclinación $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt por placa';
  @override
  String get aannameChipsKlopt =>
      'Correcto';
  @override
  String get aannameChipsHint =>
      'Toca para cambiarlo en Ajustes.';
  @override
  String get snelVragen =>
      '¿Ahora o más tarde?';
  @override
  String get snelVragenUitleg =>
      'Cuánto sol tienes si empiezas en otro momento.';
  @override
  String snelGepland(String tijd, int pct) =>
      '¿Empiezas a ${_las(tijd)}, como está previsto? Entonces ${approxPercent(pct)} de la electricidad viene de tu propio sol.';
  @override
  String snelNu(int pct) =>
      '¿Empiezas ahora? Entonces es ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      '¿Mejor más tarde? Entonces empieza como muy tarde a ${_las(tijd)}. Es casi igual de bueno.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      '¿Tiene que ser dentro de $duur? Entonces empieza a ${_las(tijd)}. Así ${approxPercent(pct)} viene de tu propio sol.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Nueva previsión: ahora empieza a ${_las(nu)} (antes $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Eclipse de sol $venster: aquí la luna tapa hasta cerca del ${percent(procent)} del sol. Tus placas producen entonces menos energía.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Horas especiales hoy';
  @override
  String get specialTitel =>
      'Horas especiales, solo hoy';
  @override
  String get specialUitleg =>
      '¿Tu comercializadora o distribuidora te envió un mensaje sobre hoy? Escribe aquí las horas. La app planifica hoy alrededor de ellas. Mañana desaparecen.';
  @override
  String get specialLieverNiet =>
      'Mejor no usar electricidad entonces';
  @override
  String get specialJuist =>
      'Usar electricidad justo entonces (gratis o muy barata)';
  @override
  String get specialVan =>
      '¿Desde qué hora?';
  @override
  String get specialTot =>
      '¿Hasta qué hora?';
  @override
  String get specialFout =>
      'La hora de fin debe ser posterior a la de inicio.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Pediste no usar electricidad hoy de $from a $to. La app no planifica nada entonces.'
      : 'Indicaste que hoy la electricidad es gratis o muy barata de $from a $to. La app elige esas horas si puede.';
  @override
  String get prijsVanafKnop =>
      'Nuevo precio desde una fecha';
  @override
  String get prijsVanafUitleg =>
      'Por ejemplo, un contrato nuevo desde el 1 de enero. El día también puede haber pasado ya. Hasta ese día la app calcula con tu precio actual, después con el nuevo. Lo que ahorraste en años anteriores mantiene el precio antiguo. Pero lo que ahorraste ese año antes de ese día cuenta entonces con el precio nuevo.';
  @override
  String get prijsVanafDag =>
      'Desde';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Desde el $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'La app se queda a $min minutos del inicio y del fin de las horas baratas, si el programa aún cabe. El reloj de tu contador puede desviarse un poco. Esos $min minutos son una elección propia de la app.';
  @override
  String margeRandPastNiet(int min) =>
      'Con $min minutos de distancia del inicio o del fin de las horas baratas, este programa no cabe. Por eso está cerca del borde. Intenta respetar esta hora exacta.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "¿Hay un árbol o una casa delante del sol? Elige hasta qué hora o desde qué hora tus placas están a la sombra. En esas horas la app solo cuenta la luz del cielo, no el sol directo. La app recuerda el día en que lo eliges. En otros meses el sol está en otro sitio; entonces la app calcula la hora por sí misma. Un árbol que pierde sus hojas no sigue esta regla.";
  @override
  String get terugleverGrens =>
      "Tu inversor puede verter como máximo";
  @override
  String get terugleverGrensUitleg =>
      "Vacío = sin límite. Tu distribuidora o tu instalador lo sabe. La app solo lo usa para la hora de carga de tu batería.";
  @override
  String accuLaadPas(String tijd) =>
      "Deja que tu batería cargue hoy a partir de ${_las(tijd)}, no antes. Así aún tiene sitio cuando tu sol pase de tu límite. No todas las apps de batería permiten fijar una hora de inicio.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Deja que tu batería cargue mañana a partir de ${_las(tijd)}, no antes. Así aún tiene sitio cuando tu sol pase de tu límite. No todas las apps de batería permiten fijar una hora de inicio.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Si el sol llega como se espera, así conservas unos $kwh\u00A0kWh de sol que, si no, se perderían por encima de tu límite de vertido de $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment aún no puede usar la cámara. Activa la cámara en los ajustes de tu teléfono. O pega o escribe el código.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "En Alemania y Luxemburgo también pagas una tarifa de red por kWh (Netzentgelt). Está en tu factura. Súmala a «$allInBelasting».";
  @override
  String get allInEnerginet =>
      "La app no suma la tarifa de red ni la tarifa de sistema de Energinet. Aparecen aparte en tu factura. Súmalas a «$allInBelasting».";
  @override
  String get contractNorgespris =>
      "¿Tienes Norgespris? Entonces elige «$contractEen». Con Norgespris el precio de la luz es igual cada hora.";
  @override
  String get tariefPrijzenGelijk =>
      "Tus precios son iguales. Entonces la hora no cambia nada en tu factura. Mejor elige «$contractEen».";
  @override
  String get blokGelijk =>
      'El inicio y el final son iguales. Elige otra hora de final.';
  @override
  String get alNetUrenAlEr =>
      "Estas horas ya están en la lista.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Redondeado a cuartos de hora: $uren.";
  @override
  String get blokHalf =>
      'Elige una hora de inicio y una de fin. Si no, este bloque no cuenta.';
  @override
  String get prijsAndereOok =>
      'Escribe también el otro precio.';
  @override
  String contractLiepKop(String datum) =>
      "Tu contrato duraba hasta el $datum. ¿Siguen bien tus horas baratas y tu precio?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Con los precios por hora que la app conoce ahora, pagarías unos $verschil menos por kWh que con este precio fijo. Uno o dos días dicen poco sobre un año entero.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Con los precios por hora que la app conoce ahora, este precio fijo sería unos $verschil por kWh más bajo. Uno o dos días dicen poco sobre un año entero.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      '¿Lo programas más tarde? En la app verás entonces el ajuste correcto.';
  @override
  String get gisterenAlGezet => '¿Ya programaste el temporizador anoche? Déjalo como está.';

  @override
  String meldingLaterKlaar(String tijd) =>
      '¿Lo programas más tarde? Elige el ajuste con el que termine hacia ${_las(tijd)}.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: haz que arranque mañana hacia ${_las(tijd)}.';
  @override
  String get prijsVanafKosten =>
      '¿También cambian tus costes de vertido? Cámbialos tú ese día.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'La hora cambia poco tu factura';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Tu bomba de calor usa ella misma el sol. Queda muy poco para tus aparatos.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "ninguna";
  @override
  String stroomkaartGoedkoop(String tijden) => "Barato: $tijden";
  @override
  String get stroomkaartTikHint => "Toca una hora para ver más.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Sigue gratis: las horas baratas de hoy y, cuando se conozcan los precios, las de mañana.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag un ciclo de un aparato puede recibir ${approxKwh(kwhDag)} de sol propio, ${isToday ? 'hoy' : 'mañana'} ${approxKwh(kwhNu)}. La app solo dice «deja los electrodomésticos» si un día posterior da al menos $grens\u00A0kWh más.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag un ciclo de un aparato puede recibir ${approxKwh(kwhDag)} de sol propio, ${isToday ? 'hoy' : 'mañana'} ${approxKwh(kwhNu)}. ${isToday ? 'Hoy' : 'Mañana'} no hay un buen momento soleado para tus aparatos; ese día, probablemente sí.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "¿Las mismas placas? Entonces la app borra la sombra y lo que aprendió sobre tus placas. Tus placas${batterij ? ' y tu batería' : ''} se quedan.";
  @override
  String get verhuisKoppelVraag =>
      "¿Te llevas tus aparatos conectados?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Conectados: $namen.\n\nSi te los llevas, conserva las conexiones. ¿Se quedan? Entonces la app deja de leerlos y borra sus claves y contraseñas de este teléfono. ¿Te llevas solo algunos? Consérvalas por ahora y desconecta el resto en «$plek».";
  @override
  String get verhuisKoppelHoud => "Conservar las conexiones";
  @override
  String get verhuisKoppelWeg => "Borrar las conexiones";
  @override
  String verhuisOokGewist(String namen) => 'También se borra: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Con «$ja» también se borra: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Elige un número entre $van y $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "También se borran tus propios precios de la luz y tus respuestas sobre tu contrato.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Este temporizador no llega más allá de lo que dura el programa. Entonces la app te da una hora para encenderlo tú.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "¿Has vuelto a configurar la app? Entonces elige «$bestand». Ahí están tus datos de antes.";
  @override
  String get backupTelefoonKwijt =>
      "¿La carpeta está en este teléfono? Entonces la copia se pierde si pierdes el teléfono o se rompe. Guarda también el archivo en otro sitio de vez en cuando.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Primero, la app guarda una copia de tus datos actuales en tu carpeta de copias. Esa copia lleva «voor-overzetten» en el nombre.";
  @override
  String get verhuisKopieMislukt =>
      "No se pudo hacer la copia. No ha cambiado nada. ¿Quieres pasar los datos de todos modos? Desactiva primero la copia de seguridad automática.";
  @override
  String get backupVoorOverzetten =>
      "¿Volver a como estaba antes de pasar un archivo? Elige el archivo con «voor-overzetten» en el nombre.";
  @override
  String get backupGemaakt => "Copia de seguridad hecha.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "¿Tienes un contador digital y tu kit entrega menos de $watts vatios? Entonces no tienes que darlo de alta. En todos los demás casos, dalo de alta con tu distribuidora.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "No encontramos un límite oficial aquí. La app cuenta con kits de hasta $watts vatios.";
  @override
  String get regelStekkerMelden =>
      "Comunica tu kit a tu distribuidora eléctrica.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Por debajo de $watts vatios y con un contador digital, no tienes que comunicar tu kit. A partir de $watts vatios, o con un contador antiguo, comunícalo a tu distribuidora eléctrica.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Mira también si el precio de las horas baratas es de verdad más bajo. Muchas comercializadoras cobran lo mismo.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Peaje de red por encima de tu potencia de referencia";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Te has mudado. Puede que ahora tengas otra distribuidora.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Se trata de cómo carga tu coche, no de la conexión de tu casa. ¿No lo sabes? Elige 1 fase.${noordAmerika ? ' En EE. UU. y Canadá un cargador doméstico, de 120 o 240 V, es siempre de 1 fase.' : ''}";
  @override
  String get ampUitleg =>
      "Lo encuentras en la app o en la placa de características de tu cargador. Si tu coche carga con menos intensidad, elige lo que admite el coche.";
  @override
  String autoGemeten(String kw) =>
      "Medido por tu cargador: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Usar";
  @override
  String get autoZelfUitleg =>
      "Entonces la app no te da horas de carga para tu coche.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Pon entonces la intensidad de carga a $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "La app calcula por ahora con 1 fase y $amps\u00A0A de intensidad de carga. ¿Tienes 3 fases u otra intensidad? Entonces cámbialo en $where."
      : "La app calcula por ahora con 1 fase y $amps\u00A0A de intensidad de carga. ¿Cargas con otra intensidad? Cámbialo en $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Nevera: kWh al año (en la etiqueta energética)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "¿Es correcto? En una batería suele poner Ah. $ah\u00A0Ah son ${withKwh(kwh12)} a 12\u00A0V, ${withKwh(kwh24)} a 24\u00A0V o ${withKwh(kwh48)} a 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "¿Estás de viaje? Elige entonces en $instellingen → $grpPlaatsPanelen → $grpPlaats dónde estás ahora. Mira también si la orientación de tus placas sigue bien.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} al día";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Consumo fijo al día, sin los aparatos grandes: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "¿Baja tu batería del ${percent(pct)} de la parte utilizable? Entonces la app dice que el día va justo. Es tu reserva, por si la previsión del tiempo falla.";
  @override
  String get aannameOgStart =>
      "¿La app no sabe cuánto tiene tu batería? Entonces calcula como si la parte utilizable estuviera a la mitad.";
  @override
  String aannameOgWeg(String kwh) =>
      "¿Estás fuera? Entonces la app cuenta ${withKwh(kwh)} al día. Si no pones nada, es una cuarta parte de tu consumo fijo.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "El precio en las horas baratas es más alto que en las horas caras. ¿Es correcto?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Un consejo cuenta en cuanto tocas «$doeIk».';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "No tienes placas solares y la app no puede mostrar tus precios por hora. Mientras sea así, todo en la app sigue siendo gratis.";
  @override
  String get gratisVoorJouProefAl =>
      "No tienes placas solares y pagas el mismo precio todo el día. Entonces no hay nada que bloquear: todo en la app sigue siendo gratis. Si añades placas, horas baratas o precios por hora, no empieza una nueva prueba gratuita. Tu prueba anterior sigue contando.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Este archivo es demasiado grande. Un archivo de SunMoment es mucho más pequeño. Elige el archivo que creó tu teléfono antiguo.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Lugares: GeoNames (CC BY 4.0). Curvas de consumo de los aparatos: REFIT, University of Strathclyde (CC BY 4.0). Año solar por lugar: PVGIS, © Unión Europea. La app ha modificado estos datos.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Vacío = sin límite. Tu distribuidora o tu instalador lo sabe. La app pone entonces los aparatos pesados preferiblemente en las horas en que tu sol supera ese límite.";
  @override
  String get eigenGrens =>
      "Potencia máxima de tu conexión";
  @override
  String get eigenGrensUitleg =>
      "Vacío = sin límite. Por ejemplo tu interruptor general o la potencia contratada. La app avisa cuando tu plan en total supera el límite. Solo el coche recibe entonces otra hora o una intensidad de carga menor; lo demás se queda igual. En kW: 3 × 25\u00A0A son unos 17 kW, 1 × 40\u00A0A unos 9 kW.";
  @override
  String get eigenGrensIt =>
      "En Italia la mayoría de las casas tienen 3\u00A0kW; el contador permite al menos un 10\u00A0% más, unos 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Uno tras otro, no a la vez: así es más fácil no pasar de tu límite de $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Hacia ${_las(tijd)} tu plan consume en total unos $kw. Es más que tu límite de $grens. Pon un aparato más tarde.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "A la vez: $lijst. La app suma una estimación de lo que gasta el resto de la casa.";
  @override
  String get eigenGrensDeAuto => "el coche";
  @override
  String get eigenGrensDeBoiler => "el termo";
  @override
  String eigenGrensAuto(String pad) =>
      "¿Se carga el coche a esa hora? Elige una intensidad de carga más baja ($pad) o carga más tarde.";
  @override
  String get klaarVoor =>
      "Listo antes de";
  @override
  String get klaarVoorUitleg =>
      "¿Tiene que acabar a tiempo? Entonces la app elige el mejor momento que termina antes.";
  @override
  String get klaarVoorGeen =>
      "Sin hora fija";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam, para terminar antes de ${_las(tijd)}: unos $kwh menos de sol propio que en el mejor momento.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam, para terminar antes de ${_las(tijd)}: hoy no cabe en tu sol.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Mañana el sol no llenará tu batería. ¿Quieres cargarla esta noche en las horas baratas ($van–$tot)? Entonces bastan unos $lo a $hi\u00A0kWh. Solo una estimación: la app no está conectada a tu batería, no conoce el nivel real y no controla nada.";
  @override
  String get accuNetDynamisch =>
      "Con precios que cambian cada hora, la app no da consejo sobre cargar tu batería de la red esta noche: necesita horas baratas fijas.";
  @override
  String get accuNetNiet =>
      "Mañana el sol llena tu batería. Entonces no hace falta cargarla de la red esta noche. Solo una estimación: la app no está conectada a tu batería, no conoce el nivel real y no controla nada.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Mañana el sol no llenará tu batería. ¿Quieres cargarla esta noche en las horas baratas ($van–$tot)? Entonces bastan unos $lo a $hi\u00A0kWh. Una estimación a partir del nivel actual de tu batería conectada. La app no controla nada.";
  @override
  String get accuNetNietGemeten =>
      "Mañana el sol llena tu batería. Entonces no hace falta cargarla de la red esta noche. Una estimación a partir del nivel actual de tu batería conectada. La app no controla nada.";
  @override
  String get accuZonderPanelen =>
      "Sin placas, tu batería solo se carga de la red.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Eso es aproximadamente del $lo al $hi\u00A0% de tu batería.";
  @override
  String get accuNetPiek =>
      "Carga despacio, repartido en esas horas, no a plena potencia: así la carga no marca un nuevo pico mensual.";
  @override
  String get accuNetGrens =>
      "Carga despacio, repartido en esas horas, no a plena potencia: así tu casa, con el coche y otros aparatos, se queda más fácilmente por debajo de tu propio límite.";
  @override
  String get vergelijkMetPanelen =>
      "Con placas, esta cuenta solo trata de la electricidad que tomas de la red.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Aquí se compensa por franja horaria: la electricidad solar que viertes de día suele valer menos si consumes por la noche. Así que usarla en casa de día compensa.";
  @override
  String get regelPiekPerDag =>
      "Una parte de tu coste de red depende del cuarto de hora con tu consumo más alto de cada día. Esos picos diarios se suman en toda la factura. Muchos aparatos grandes a la vez la encarecen.";
  @override
  String get regelPiekAfschakelen =>
      "Tienes una potencia contratada. Si usas más a la vez, el contador corta la luz y tienes que volver a conectarla. Muchos aparatos grandes a la vez pueden hacerlo saltar.";
  @override
  String get piekNotitieAfschakelen =>
      "Uno tras otro, no a la vez: así no superas tu potencia contratada y el contador no corta la luz.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Contrato hasta";
  @override
  String get contractTotUitleg =>
      "¿Pones la fecha de fin? Unas seis semanas antes verás una sola tarjeta, tranquila, para revisar tu contrato.";
  @override
  String get nietIngevuld =>
      "Sin rellenar";
  @override
  String contractEindeKop(String datum) =>
      "Tu contrato dura hasta el $datum. Buen momento para revisar con calma:";
  @override
  String get contractKijkUren =>
      "si tiene horas baratas, y cuáles";
  @override
  String get contractKijkTerug =>
      "lo que te cuesta o te da la electricidad que viertes";
  @override
  String get contractKijkSoort =>
      "un precio fijo o un precio por hora";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Comparar el vertido";
  @override
  String get terugVergelijkUitleg =>
      "¿Cuánto te daría verter a la red con otra oferta? Introduce los importes de una oferta que hayas encontrado tú.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Tu compensación ahora: $vergoeding por kWh vertido.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Tus costes de vertido ahora: $kosten por kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Tus costes de vertido al año (importe fijo o por tramo)";
  @override
  String get terugVergelijkVergoeding =>
      "Compensación de la oferta por kWh vertido";
  @override
  String get terugVergelijkKosten =>
      "Costes de vertido de la oferta por kWh (ninguno: déjalo vacío)";
  @override
  String get terugVergelijkVast =>
      "Costes de vertido de la oferta al año, importe fijo o por tramo (ninguno: déjalo vacío)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Si viertes tanto como el año pasado (${withKwh(kwh)}), esta oferta te da ${approx(bedrag)} más al año. Es una estimación.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Si viertes tanto como el año pasado (${withKwh(kwh)}), tu propio contrato te da ${approx(bedrag)} más al año. Es una estimación.";
  @override
  String get terugVergelijkNodig =>
      "Introduce la compensación de la oferta y los kWh que vertiste el año pasado. Así la app compara.";
  @override
  String get terugVergelijkEigenNodig =>
      "Primero introduce tu propia compensación por kWh vertido. Así la app podrá comparar.";
  @override
  String get terugVergelijkGrens =>
      "Así calculamos: tus kWh del año pasado por la compensación menos los costes por kWh, menos los costes al año. Otros costes y descuentos no se incluyen.";
  @override
  String get terugVergelijkUurprijs =>
      "Recibes el precio de cada hora por lo que viertes. Por eso la app no puede comparar el vertido con una compensación fija.";
  @override
  String get slimStekkerKopieer =>
      "Copiar horas para un enchufe inteligente";
  @override
  String get slimStekkerUitleg =>
      "Texto sencillo para la app de tu enchufe o de tu coche. No se conecta ni se envía nada.";
  @override
  String slimStekkerAuto(String venster) =>
      "Cargar el coche: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Copiado. Pégalo en la app de tu enchufe o de tu coche.";
  @override
  String get machineNotitie =>
      "Nota junto a la máquina";
  @override
  String get machineNotitieUitleg =>
      "Una línea que ves cuando estás junto a la máquina, por ejemplo: elegir el programa Eco 40.";
  @override
  String get systeemTitel =>
      "Tu instalación";
  @override
  String get systeemUitleg =>
      "Para más adelante: quién la instaló y hasta cuándo dura la garantía. Todo puede quedar vacío. Va en tu copia de seguridad.";
  @override
  String get systeemInstallateur =>
      "Instalador";
  @override
  String get systeemGeplaatst =>
      "Instalada el";
  @override
  String get systeemGarantie =>
      "Garantía hasta";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Nivel: ${percent(pct)} ($moment). La app cuenta desde ahí.";
  @override
  String get boilerOpwarmUren =>
      'Tiempo de calentamiento (desde frío)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Fuente: MeteoSwiss (ICON-CH), CC BY 4.0, modificado";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generador: ${isToday ? 'hoy' : 'mañana'} no hace falta. El sol llena la batería de todos modos.";
  @override
  String ogWeerVoor(String plaats) =>
      "El tiempo es para $plaats. ¿Estás en otro sitio? Elige el lugar ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "¿Más de $max? Elige $max. En $pad añades el resto como un segundo faldón del tejado.";
  @override
  String get aannamePanelenGeschat =>
      "El número de placas es una estimación: al configurar aún no lo sabías.";
  @override
  String get accuStandHuisUitleg =>
      "Mira en la app de tu batería o de tu inversor. Escribe el porcentaje que aparece.";
  @override
  String get allInZonderNettarief =>
      "A eso se suma la tarifa de red de tu distribuidora. La app sí lo cuenta.";
  @override
  String frAchtUren(String duur) =>
      "En Francia, un contador con horas valle tiene 8 horas valle al día. Has puesto $duur. ¿Falta un tramo, por ejemplo por la tarde?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× con tu sol';
  @override
  String get hetHelePlan =>
      "El plan completo";
  @override
  String get gebruiktAanname =>
      "Es un ciclo normal: la app supone este consumo.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: para la app un programa dura $duur.";
  @override
  String get timerAndersKop =>
      "¿No encaja del todo?";
  @override
  String timerAndersUitleg(String geen) =>
      "¿Tu máquina solo deja elegir una hora de inicio, como inicio a las 10:00? Elige entonces «$geen» y pon esa hora tú. La app solo planifica entonces los días en que hay alguien en casa. ¿Tu temporizador no baja tanto como dice la app? Entonces enciende la máquina en ese mismo momento.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Tu batería enchufable no se llena: tu sol le mete ${approxKwh(kwh)}. Lo que pones de día viene directo de tus placas.";
  @override
  String kaartSluitenVan(String titel) =>
      "Cerrar: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Contado como $bedrag por kWh.";
  @override
  String get ogGeneratorOok =>
      "¿Cargas con toma de puerto o mientras conduces? Pon aquí esas horas y kW.";
  @override
  String get ecoDuurtLanger =>
      "Eso sí, tarda más.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam, para terminar antes de ${_las(tijd)}: cuesta más que en el momento más barato.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam, para terminar antes de ${_las(tijd)}: no cabe. Sin esa hora de fin sí habría un momento.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'No actualizado: se eliminó la vivienda de esta conexión, así que la app ya no comparte nada. Para volver a compartir, toca «$huisOntkoppelen». Después pide el código a la otra persona de tu hogar y toca «$huisHebCode».';
  @override
  String get uitnodigingUitleg =>
      'Envía este código al teléfono nuevo o deja que escanee el código QR. Ese teléfono mostrará un número; toca aquí el mismo número. Solo entonces queda conectado.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Válido hasta ${_las(tijd)}, para un teléfono.';
  @override
  String get uitnodigingGeldig =>
      'El código funciona una vez, durante 10 minutos.';
  @override
  String get uitnodigingMaken =>
      'Creando la invitación…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Sin conexión con el servidor que une los teléfonos. Inténtalo de nuevo.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam quiere conectarse. ¿Qué número aparece en ese teléfono?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Un teléfono quiere conectarse. ¿Qué número aparece en ese teléfono?';
  @override
  String get uitnodigingWeigerKnop =>
      'No lo conozco, rechazar';
  @override
  String get uitnodigingGeweigerd =>
      'Rechazado. No se ha compartido nada.';
  @override
  String get uitnodigingKlaar =>
      'Conectado. Ahora se comparten los datos de la casa.';
  @override
  String get uitnodigingMislukt =>
      'No se pudo conectar. No se ha compartido nada; crea un código nuevo.';
  @override
  String get uitnodigingFoutGetal =>
      'Ese número no era correcto. No se ha compartido nada; crea un código nuevo.';
  @override
  String get uitnodigingTeVeel =>
      'Dos teléfonos usaron este código. Por seguridad se ha detenido; no se ha compartido nada.';
  @override
  String get uitnodigingVerlopen =>
      'Este código ha caducado. No se ha compartido nada.';
  @override
  String get uitnodigingNieuw =>
      'Crear un código nuevo';
  @override
  String get uitnodigingGetalTitel =>
      'Toca este número en el teléfono que ya está conectado';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Toca el número $getal en el teléfono que ya está conectado.';
  @override
  String get uitnodigingWachten =>
      'Esperando al otro teléfono…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Esperando a $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Este código ya no funciona. Pide uno nuevo.';
  @override
  String get hOntkoppeld =>
      'Desconectado. Este teléfono ya no comparte nada.';
  @override
  String get hOntkoppeldLater =>
      'Desconectado. El servidor se actualizará en cuanto vuelva a haber conexión.';
  @override
  String get hTeVaakGeprobeerd =>
      'Demasiados intentos de conexión desde esta red en la última hora. Inténtalo de nuevo dentro de una hora.';
  @override
  String hTeVaakOver(int m) =>
      'Demasiados intentos de conexión desde esta red en la última hora. Inténtalo de nuevo dentro de ${_plural(m, one: '1 minuto', other: '$m minutos')}.';
  @override
  String get hScanGeenCode =>
      'Este código QR no es un código de conexión. Apunta la cámara al código QR del otro teléfono.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Sigue sin poder leerse. Restaura tu copia de seguridad o configura la app de nuevo.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Llevar también las claves de los aparatos (cifradas)";
  @override
  String get backupSleutelsUitleg =>
      "Así no tienes que volver a conectar tus aparatos en un teléfono nuevo. Las claves van cifradas en tu archivo, con una frase de contraseña que solo tú conoces.";
  @override
  String get backupSleutelsKies =>
      "Elige una frase de contraseña";
  @override
  String get backupSleutelsWaarschuwing =>
      "Usa al menos 10 caracteres. Sin esta frase de contraseña no puedes recuperar las claves. No podemos ayudarte con eso. Apúntala en un lugar seguro.";
  @override
  String get backupSleutelsVeld =>
      "Frase de contraseña";
  @override
  String get backupSleutelsNogEens =>
      "Otra vez la frase de contraseña";
  @override
  String get backupSleutelsTeKort =>
      "Usa al menos 10 caracteres.";
  @override
  String get backupSleutelsNietGelijk =>
      "Las dos frases de contraseña no son iguales.";
  @override
  String get backupSleutelsAan =>
      "Activar";
  @override
  String get backupSleutelsTerugVraag =>
      "¿Recuperar las claves de los aparatos?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Este archivo tiene las claves de tus aparatos, cifradas. Escribe tu frase de contraseña para recuperarlas. ¿Te lo saltas? Entonces vuelves a conectar tus aparatos.";
  @override
  String get backupSleutelsFout =>
      "Esta frase de contraseña no es correcta. Inténtalo de nuevo.";
  @override
  String get backupSleutelsOverslaan =>
      "Saltar";
  @override
  String get backupSleutelsKlaar =>
      "Las claves de tus aparatos se han recuperado.";
  @override
  String get backupSleutelsMislukt =>
      "No se han podido recuperar. Vuelve a conectar tus aparatos.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Vuelve a iniciar sesión en estas conexiones: $namen.";
  @override
  String get huisCodeLabel =>
      'Código para conectar. Usa Copiar o Compartir.';
  @override
  String get backupSleutelsNietMee =>
      "Las claves de tus aparatos no pudieron ir en el archivo esta vez. Inténtalo más tarde.";
  @override
  String get backupMetSleutels =>
      "Con las claves de tus aparatos, cifradas.";
  @override
  String get backupZonderSleutels =>
      "Sin claves de los aparatos. Haz una copia nueva.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Usa más caracteres distintos.";
  @override
  String get backupSleutelsToon =>
      "Mostrar la frase de contraseña";
  @override
  String get backupSleutelsVerberg =>
      "Ocultar la frase de contraseña";
  @override
  String get backupSleutelsOokHier =>
      "Llevarlas también en este teléfono";
  @override
  String backupSleutelsDatum(String datum) =>
      "Este archivo es del ${datumEind(datum)} Usa la frase de contraseña que tenías entonces.";
  @override
  String get backupSleutelsInloggen =>
      "Algunas conexiones pueden pedirte igualmente que vuelvas a iniciar sesión.";
  @override
  String get backupSleutelsUitMelding =>
      "Las copias nuevas ya no llevan claves de los aparatos. Los archivos anteriores sí, cifradas.";
  @override
  String get backupSleutelsVoorstel =>
      "En los campos de abajo ya tienes una frase de contraseña segura: cinco palabras inglesas al azar. Apúntala o guárdala en tu gestor de contraseñas. También puedes escribir la tuya.";
  @override
  String get backupSleutelsAndere =>
      "Otra frase de contraseña";
  @override
  String get backupSleutelsGekopieerd =>
      "Frase de contraseña copiada. Guárdala en un lugar seguro.";
  @override
  String get backupSleutelsTeZwak =>
      "Esta frase de contraseña es demasiado fácil de adivinar. Hazla más larga con palabras que no tengan relación entre sí, o usa la propuesta.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "La lista de reglas retiradas caducó el $datum. La app la sigue usando, pero no pudo obtener una más reciente.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Volver a iniciar sesión";
  @override
  String get verhuisSleutelsInBestand =>
      "Este archivo tiene las claves de tus aparatos, cifradas. Ten a mano tu frase de contraseña.";
  @override
  String get nieuweTelefoonSleutels =>
      "Recuperar las claves de los aparatos";
  @override
  String get huisMetingenDelenAan =>
      "Compartir mis mediciones con las personas de casa";
  @override
  String get uitnodigingGastMislukt =>
      "Este teléfono no pudo guardar la conexión. Pide un código nuevo.";
  @override
  String get uitnodigingWachtOvername =>
      "Esperando a que el otro teléfono lo reciba…";
  @override
  String get uitnodigingNietOvergenomen =>
      "El otro teléfono no lo recibió. Crea un código nuevo.";
  @override
  String get uitnodigingGeenGetal =>
      "¿No ves ningún número en el teléfono nuevo? Entonces toca «$uitnodigingWeigerKnop».";
  @override
  String get uitnodigingBlijvenProberen =>
      "Sin conexión. Seguimos intentándolo.";
  @override
  String get huisUitlegPrijs =>
      "Conecta los teléfonos de tu casa. Así ves lo que otra persona ya ha puesto en marcha. Todo va cifrado: nosotros no podemos leerlo.";
  @override
  String get huisAlleenZonPrijs =>
      "Tu hogar ve lo que pusiste en marcha hoy o ayer y a qué hora, también «$alGedaan». Lo que ahorras cuenta solo en tu propio teléfono. «$vandaagNiet» es solo tuyo.";
  @override
  String get uitnodigingNieuweApp =>
      "¿Aún no tienes SunMoment en tu teléfono? Instala la app, toca «$alElders» en la primera pantalla y pega el código.";
  @override
  String get uitnodigingEerstApp =>
      "¿El otro teléfono aún no tiene SunMoment? Instala primero la app en él. El código solo funciona 10 minutos.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "En total unos $totaal\u00A0kWp ($wp por placa)";
  @override
  String get iOntkoppelenMislukt =>
      "No se pudo desconectar. Inténtalo de nuevo.";
  @override
  String get iOostEnWest =>
      "Este y oeste";
  @override
  String iRichtingGeschat(String richting) =>
      "Hasta que lo sepas, la app calcula con el lado más soleado: $richting.";
  @override
  String get iKwpWeetIk =>
      "Sé mi potencia total (kWp)";
  @override
  String get iKwpVeld =>
      "Potencia total";
  @override
  String get iKwpUitleg =>
      "Aparece en tu presupuesto o en la app de tu inversor. La app calcula el número de placas.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: si hace falta, mejor a ${_las(tijd)}";
  @override
  String get lVoorDeZon =>
      "Antes del sol, para que la secadora aproveche el sol.";
  @override
  String get bwZonEnPrijs =>
      "Elegido según el sol y el precio de la luz.";
  @override
  String get sJaarBedragFout =>
      "Escribe un importe al año, con coma o punto.";
  @override
  String get sGetalGroterDanNul =>
      "Escribe un número mayor que 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Sin sol tu casa usa $avondKw\u00A0kW por la noche (tu propia cifra) y $nachtKw\u00A0kW de madrugada (elegido por la app).${warmtepompKw == null ? '' : " Tu bomba de calor también cuenta después del sol: unos $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Has indicado tú que de lo que entra vuelve a salir el ${percent(pct)}. La app calcula con esa cifra.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Batería $nu en la última medición ($tijd), mínimo $laag, máximo $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Medido mientras la app estaba abierta, aquí o en el teléfono de alguien de tu hogar.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'En marcha desde ${_las(aan)} · termina hacia ${_las(klaar)}';
  @override
  String akAanKlaar(String aan) =>
      'Arrancó a ${_las(aan)} · terminado';
  @override
  String get akAllesKlaar =>
      'Todo terminado.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment es una app independiente de Gala Apps. Los fabricantes mencionados no han hecho, probado ni aprobado la app y no dan ayuda con ella. Las marcas pertenecen a sus dueños y solo aparecen aquí para decir qué aparato puedes leer.";
  @override
  String get koppelAlleenEigen =>
      "Conecta solo un aparato que sea tuyo o que puedas gestionar. Si es de tu casero o de otra persona, pregunta primero. Nunca te saltes una contraseña ni otra protección.";
  @override
  String get koppelGevorderden =>
      "Para usuarios avanzados";
  @override
  String get koppelGevorderdenUitleg =>
      "Estos aparatos se leen por Modbus u otra interfaz sin contraseña. La activas tú o tu instalador. Lee primero el aviso.";
  @override
  String get koppelOpenWaarschuwing =>
      "Lee esto antes de activar esta interfaz. No tiene contraseña. Mientras está activada, cualquier aparato de tu red doméstica, también el de un invitado o uno infectado, puede leer tu aparato y a veces también controlarlo. No abras en tu router ningún puerto hacia este aparato. Vuelve a desactivar la interfaz cuando ya no uses la conexión: desconectar en SunMoment no lo hace. ¿Dudas? Déjala desactivada; la app también funciona sin conexión.";
  @override
  String get koppelOpenUit =>
      "Vuelve a desactivar la interfaz en tu aparato cuando ya no la uses.";
  @override
  String get koppelNieuwLabel =>
      "Conectar es nuevo y aún está poco probado. La prueba muestra enseguida si te funciona.";
  @override
  String get koppelNieuwUitleg =>
      "Esta conexión se hizo según la documentación del fabricante, pero aún no la ha confirmado un informe de prueba de un aparato real; la prueba de abajo muestra enseguida si te funciona.";
  @override
  String get koppelGarantieAlgemeen =>
      "La app solo lee mediciones y no envía ningún ajuste a tu aparato. La garantía es cosa del fabricante; si dudas, mira tus condiciones de garantía.";
  @override
  String get koppelGarantieMaker =>
      "La app solo lee; si dudas, mira tus condiciones de garantía.";
  @override
  String get koppelGarantieBosch =>
      "La app crea una sola vez una clave de acceso en tu pasarela y no envía ningún otro ajuste. Desconectar no quita esa clave de la pasarela. Si dudas, mira tus condiciones de garantía.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL escribe que cualquier uso indebido pone fin a la garantía.";
  @override
  String get koppelGarantieAnker =>
      "Anker escribe que un uso indebido puede afectar a la garantía o dañar el aparato.";
  @override
  String get koppelGarantieVictron =>
      "Victron ofrece Modbus TCP tal cual, gratis y sin garantía.";
  @override
  String get koppelGarantieFritz =>
      "AVM no da ninguna garantía sobre esta interfaz y puede cambiarla sin aviso.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong escribe que usas esta interfaz bajo tu propio riesgo y que SunStrong no asume ninguna responsabilidad.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber escribe que no garantiza estabilidad, ayuda ni compatibilidad para integraciones como esta.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU escribe que usas esta interfaz bajo tu propio riesgo y que puede cambiar.";
  @override
  String get vKoppelDruk =>
      "El dispositivo responde, pero ahora no da datos. Quizá se esté encendiendo. Vuelve a intentarlo en un minuto.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "El servidor de $merk pide a la app que espere. Vuelve a intentarlo en un cuarto de hora.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "El servidor de $merk da un error ahora mismo. No puedes hacer nada al respecto. Vuelve a intentarlo más tarde.";
  @override
  String get vKoppelKaartOnbekend =>
      "El dispositivo da una respuesta que la app no conoce. Toca aquí para probarlo de nuevo.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Esta no es la unidad principal de tu sistema EcoFlow. Escribe la dirección IP de la unidad principal.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Tu FRITZ!Box responde, pero ahora no ve ningún FRITZ!Smart Energy 250. ¿Está encendido y registrado en tu FRITZ!Box?";
  @override
  String get vKoppelGeenVerseMeting =>
      "El dispositivo responde, pero ahora no tiene una medición reciente. Mira en la app del dispositivo si sigue midiendo.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Días contados: $n de $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Tus placas producen alrededor del ${percent(pct)} de lo que prevé la app. Es llamativamente alto. ¿Son correctos el número de placas y la potencia por placa?";
  @override
  String get vWaakhondGrens =>
      "Indicaste un límite para lo que puedes verter a la red. En días de sol ese límite puede frenar tus placas. Entonces es normal que produzcan menos.";
  @override
  String get vCsvLeeg =>
      "Todavía no hay usos en tu registro. Por eso aún no hay nada que compartir.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} de $year';
  @override
  String get perMaand =>
      'Mes a mes';
  @override
  String get perMaandTelefoon =>
      'Estos son los ciclos de este teléfono.';
  @override
  String perMaandEerder(String sinds) =>
      'La app ya no sabe el mes de los ciclos más antiguos. Sí cuentan en «$sinds».';
  @override
  String eersteBeurt(String maand) =>
      'Primer ciclo: $maand';
  @override
  String get balkonOvernemen =>
      'Tengo este kit';
  @override
  String get balkonOvernemenUitleg =>
      'Entonces la app planifica tus electrodomésticos con el sol de este kit.';
  @override
  String klokVerzetOp(String datum) =>
      'El $datum cambia la hora. Mira aquí otra vez ese día: el horario puede ser otro.';
  @override
  String meldTijdTip(String tijd) =>
      'Sueles poner en marcha los electrodomésticos hacia ${_las(tijd)}. El aviso puede llegar justo antes.';
  @override
  String meldTijdZet(String tijd) =>
      'Poner el aviso a ${_las(tijd)}';
  @override
  String get nachtMeten =>
      'Calcúlalo con tu contador';
  @override
  String get nachtMetenUitleg =>
      'Lee el contador al acostarte y al levantarte, con las cifras después de la coma. En esas horas no pongas la lavadora ni el lavavajillas y no cargues el coche. ¿Hay dos lecturas? Súmalas.';
  @override
  String get nachtStandAvond =>
      'Lectura al acostarte';
  @override
  String get nachtStandOchtend =>
      'Lectura al levantarte';
  @override
  String get nachtUren =>
      'Horas entre las dos';
  @override
  String nachtUitkomst(String watt) =>
      'Tu casa consume entonces unos $watt.';
  @override
  String get nachtKanNiet =>
      'Esto no puede ser. Revisa las lecturas y las horas.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Por eso arranca hacia ${_las(echt)} y no en el mejor momento, hacia ${_las(best)}.";
  @override
  String aiStapPrecies(String tijd) =>
      "Si haces el ajuste a ${_las(tijd)}, sí arranca en el mejor momento.";
  @override
  String aiMorgenAan(String tijd) =>
      'Enciende mañana a ${_las(tijd)}.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Hoy no hay ningún momento para: $namen.' : 'Mañana no hay ningún momento para: $namen.'} Has pedido no planificar nada entre ${_las(van)} y ${_las(tot)}.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: hoy con tu batería, desde ${_las(tijd)}" : "$name: mañana con tu batería, desde ${_las(tijd)}";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Ahora sobran $kw\u00A0kW, suficiente para: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Los precios por hora de aquí son una previsión (última actualización: $tijd). Ahora no hay ninguna más reciente, así que los precios pueden ser distintos.";
  @override
  String backupLogBestand(String bestand) =>
      "¿Te faltan entradas antiguas? Entonces elige «$bestand». Es de antes de que se dañara el registro.";
  @override
  String get logBeschadigd =>
      "Una parte de tu registro estaba dañada y no se podía leer. Por eso aquí pueden faltar entradas antiguas. A partir de ahora la app sigue contando como siempre.";
  @override
  String get opbrengstTitelDag =>
      "Introducir la producción de tus placas";
  @override
  String get opbrengstVraagDag =>
      "¿Cuántos kWh marca la app de tu inversor para este día?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "La app preveía $verwacht ese día. Es una gran diferencia. ¿Son correctos el número y el día? Entonces toca «$knop» otra vez.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "La app prevé ahora un ${percent(pct)} menos. Se debe a tus respuestas a «$vraag»."
      : "La app prevé ahora un ${percent(pct)} más. Se debe a tus respuestas a «$vraag».";
  @override
  String get tipLijnLijst =>
      "En un día cálido y soleado, tiende la ropa fuera en lugar de usar la secadora.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "En las horas medidas, la app preveía $kwh de sol.";
  @override
  String csvBereik(int dagen) =>
      "El archivo contiene tus ciclos de los últimos $dagen días.";
  @override
  String bespaardBekend(String bedrag) =>
      "Ahorrado en los ciclos con precio conocido: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Horas fijas sin luz';
  @override
  String get stroomuitvalHint =>
      '¿Se va la luz según un horario? Indica las horas.';
  @override
  String get stroomuitvalUitleg =>
      '¿Se va la luz en tu casa según un horario? Indica aquí esas horas. La app no planifica nada en ellas, ni en el cuarto de hora de antes y de después. ¿Cambia el horario? Cámbialo aquí, porque la app no lo consulta por su cuenta.';
  @override
  String get stroomuitvalDagen =>
      '¿Qué días?';
  @override
  String get stroomuitvalNacht =>
      '¿Pasa de la medianoche? Elige entonces el día en que empieza.';
  @override
  String get stroomuitvalGeenDag =>
      'Elige al menos un día.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: la luz se va antes del inicio. El temporizador puede perder su ajuste. Es mejor ponerlo después de las $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Según tu horario, la luz se va en las horas de sol ($uren). Por eso la app no planifica nada entonces.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Hoy no hay momento para: $namen. La app no planifica nada en tus horas sin luz ($uren).'
          : 'Mañana no hay momento para: $namen. La app no planifica nada en tus horas sin luz ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Sin luz según tu horario: $uren.';
}

/// "las 13:00" but "la 01:00": one o'clock takes the singular article.
String _las(String t) =>
    t.startsWith('01:') || t.startsWith('1:') ? 'la $t' : 'las $t';
