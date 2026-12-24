import '../data/countries.dart';
import '../data/world_countries.dart';

/// Masterplan P11 (batch 7): the phone's own region from native code
/// (Android: the country of the mobile network or SIM; iOS: the Region in
/// Settings, which can differ from the language's region). A hint for the
/// country in onboarding only: no permission, nothing stored or sent, and
/// the user can always pick another country.
///
/// Returns the upper-case country code to suggest, or null when [native]
/// is no known two-letter country or says nothing new next to [localeCc].
String? phoneRegionHint(String? native, String? localeCc) {
  final cc = native?.trim().toUpperCase();
  if (cc == null || !RegExp(r'^[A-Z]{2}$').hasMatch(cc)) return null;
  if (cc == localeCc?.toUpperCase()) return null;
  final known = Country.values
          .any((c) => c != Country.world && c.name == cc.toLowerCase()) ||
      worldCountryNames.containsKey(cc);
  return known ? cc : null;
}
