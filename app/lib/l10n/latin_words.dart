/// The words of [text], Spanish as written in Spain, that people in Latin
/// America and in the United States do not have on their bill or use for
/// their things: "comercializadora", "placas", "verter", "termo",
/// "coche", "céntimos". The word that replaces one has its own gender, so
/// the words around it follow ("las placas nuevas", "los paneles
/// nuevos"). Used by the generated StringsEsLatinWords.
String latinSpanish(String text) {
  var t = text;
  for (final (from, to) in _phrases) {
    if (!t.contains(from)) continue;
    t = t.replaceAllMapped(from, (m) {
      var out = to;
      for (var i = 1; i <= m.groupCount; i++) {
        out = out.replaceAll('<$i>', m[i] ?? '');
      }
      final first = m[0]!;
      return first[0] != first[0].toLowerCase()
          ? out[0].toUpperCase() + out.substring(1)
          : out;
    });
  }
  return t;
}

String? latinSpanishOrNull(String? text) =>
    text == null ? null : latinSpanish(text);

(String, String) latinSpanishPair((String, String) p) =>
    (latinSpanish(p.$1), latinSpanish(p.$2));

const _w = r'(?<![\wáéíóúñ])';
const _e = r'(?![\wáéíóúñ])';
RegExp _r(String p) => RegExp('$_w$p$_e', caseSensitive: false);

/// In this order: longer phrases before their words.
final _phrases = <(RegExp, String)>[
  // The company on the bill.
  (_r('comercializadora de electricidad'), 'compañía de electricidad'),
  (_r('comercializadora'), 'compañía eléctrica'),
  (_r('comercializadoras'), 'compañías eléctricas'),
  // Solar panels (not the rings of a cooker or a rating plate).
  (_r('las placas están realmente tumbadas'),
      'los paneles están realmente acostados'),
  (_r('las placas de balcón solo están permitidas'),
      'los paneles de balcón solo están permitidos'),
  (_r(r'de placas\. regístralas'), 'de paneles. Regístralos'),
  (_r('las placas con compensación fija por el vertido pueden estar limitadas'),
      'los paneles con compensación fija por la inyección pueden estar limitados'),
  (_r('las mismas placas(?! de cocina)'), 'los mismos paneles'),
  (_r('unas pocas placas'), 'unos pocos paneles'),
  (_r('cuántas placas'), 'cuántos paneles'),
  (_r('tantas placas'), 'tantos paneles'),
  (_r('todas (tus|sus) placas juntas'), 'todos <1> paneles juntos'),
  (_r('propias placas'), 'propios paneles'),
  (_r('placas muy inclinadas'), 'paneles muy inclinados'),
  (_r('placas nuevas'), 'paneles nuevos'),
  (_r('placas pequeñas'), 'paneles pequeños'),
  (_r('placas solares nuevas'), 'paneles solares nuevos'),
  (_r('placas solares conectadas'), 'paneles solares conectados'),
  (_r('placas solares instaladas'), 'paneles solares instalados'),
  (_r('placas(?! de cocina)'), 'paneles'),
  (_r('las paneles'), 'los paneles'),
  (_r('estas paneles'), 'estos paneles'),
  (_r('otras paneles'), 'otros paneles'),
  (_r('una placa dañada'), 'un panel dañado'),
  (_r('una pequeña placa'), 'un pequeño panel'),
  (_r('una placa'), 'un panel'),
  (_r('placa(?! de (?:características|cocina))'), 'panel'),
  // Power fed into the grid.
  (_r('coste de vertido'), 'costo de inyección'),
  (_r('de vertido'), 'de inyección'),
  (_r('del vertido'), 'de la inyección'),
  (_r('vertido máximo'), 'inyección máxima'),
  (_r('vertido limitable'), 'inyección limitable'),
  (_r('el vertido'), 'la inyección'),
  (_r('vertid(o|a|os|as)'), 'inyectad<1>'),
  (_r('y verter'), 'e inyectar'),
  (_r('y vierte'), 'e inyecta'),
  (_r('verter(la|lo|las|los|)'), 'inyectar<1>'),
  (_r('vertiste'), 'inyectaste'),
  (_r('vierto'), 'inyecto'),
  (_r('viertes'), 'inyectas'),
  (_r('viertas'), 'inyectes'),
  (_r('vierte'), 'inyecta'),
  (_r('vierten'), 'inyectan'),
  (_r('viertan'), 'inyecten'),
  (_r('el balance neto'), 'la medición neta'),
  (_r('del balance neto'), 'de la medición neta'),
  (_r('balance neto'), 'medición neta'),
  // Money.
  (_r('coste'), 'costo'),
  (_r('costes'), 'costos'),
  (_r('céntimo'), 'centavo'),
  (_r('céntimos'), 'centavos'),
  (_r('peaje de red'), 'cargo de red'),
  (_r('peajes'), 'cargos de red'),
  // Things at home.
  (_r('termo'), 'calentador de agua'),
  (_r('termos'), 'calentadores de agua'),
  (_r('coche'), 'auto'),
  (_r('coches'), 'autos'),
  (_r('la nevera'), 'el refrigerador'),
  (_r('nevera'), 'refrigerador'),
  (_r('la colada está lista'), 'el lavado está listo'),
  (_r('de la colada'), 'del lavado'),
  (_r('la colada'), 'el lavado'),
  (_r('colada'), 'lavado'),
  (_r('computadora u ordenador'), 'computadora'),
  (_r('el portátil'), 'la laptop'),
  (_r('portátil'), 'laptop'),
  (_r('móvil'), 'celular'),
  (_r('tejado'), 'techo'),
  (_r('vatio'), 'watt'),
  (_r('vatios'), 'watts'),
];
