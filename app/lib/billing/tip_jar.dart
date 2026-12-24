/// The tip jar (r4-m5, review 4 #49). The product decision of 8 November
/// 2026: only after the launch, on the "SunMoment heeft zichzelf
/// terugverdiend" card, never as a pop-up. Widened on 23 November 2026
/// (free1, internal notes): on, and also in Settings, "SunMoment
/// volledig", for whoever has the full version (bought or free on
/// request). Needs the two products in Play Console and App Store Connect
/// (internal notes, "Fooienpot"); each button shows only while the
/// store gives its product, and with neither the tip line shows nothing
/// (ui/tip_jar_row.dart).
library;

/// On (free1, 23 November 2026). Off: no tip button anywhere, and the
/// store is never asked for the tip's price.
const kTipJar = true;

/// The small tip, one of the two consumable tip products ([bigTipProductId]
/// is the other; owner, 23 November 2026, later the
/// same day: one product of € 0,99 instead of three fixed amounts; the
/// stores convert for the other currencies). Id as in internal notes.
/// The earlier "sunmoment_fooi_klein" was never created in either store.
const tipProductId = 'sunmoment_fooi_mini';

/// The big tip: one consumable product of € 4,99, always one at a time
/// (owner, 28 November 2026, internal notes). The id was never used
/// before in either store.
const bigTipProductId = 'sunmoment_fooi_groot';

/// The tip products the store is asked for.
const tipProductIds = [tipProductId, bigTipProductId];

/// The owner's ceiling on tips in one transaction (23 November 2026:
/// "plus" it up to 100 times, so one tip is N × € 0,99). Never reached in
/// practice: the App Store stops at [kAppleTipMaxQuantity] and on Google
/// Play the app offers 1 and Play's own sheet picks the number (its limit
/// is set in Play Console). Only an upper bound for the stepper.
const kTipMaxQuantity = 100;

/// The App Store's own limit on the quantity of one consumable purchase
/// (StoreKit, Product.PurchaseOption.quantity and SKPayment.quantity: "The
/// maximum value is 10"). The stepper stops there on iOS.
const kAppleTipMaxQuantity = 10;
