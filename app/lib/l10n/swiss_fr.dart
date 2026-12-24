import 'strings_fr.dart';

/// French as written in Switzerland (Romandie): the decimal comma stays
/// ("CHF 0,27"), but groups of thousands take "’" like German and Italian
/// in Switzerland (P024-1). Source: Unicode CLDR, locale fr-CH, latn
/// number symbols (decimal ",", group "’"), checked 2026-12-05.
class StringsFrCh extends StringsFr {
  const StringsFrCh();

  @override
  String get thousandsSeparator => '’';
}
