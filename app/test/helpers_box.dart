// Kernflow round A, A4: Today has one box with one card a day
// (ui/today/card_budget.dart). A test about one card says that it is
// that card's turn: every other card had the place on an earlier day (so
// it waits behind a card that never had it).
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/ui/today/card_budget.dart';

/// The box's stored state ([boxKey]) in which [card] is the next one:
/// every other card (each question on its own) had the place on [day].
String boxTurnJson(BoxCard card, {String day = '2000-01-01'}) =>
    jsonEncode(BoxState(seen: {
      for (final c in BoxCard.values)
        if (c != card && c != BoxCard.ask) c.name: day,
      if (card != BoxCard.ask)
        for (final q in const ['appliances', 'home', 'notify', 'battery'])
          'ask:$q': day,
    }).toJson());

/// Stores [boxTurnJson]: the next card of the box is [card].
Future<void> boxTurn(BoxCard card) =>
    SharedPreferencesAsync().setString(boxKey, boxTurnJson(card));

/// A night passes for the box: the day's place is free again (what each
/// card had before stays remembered). Pump Today again after it.
Future<void> boxNextDay() async {
  final state = await BoxState.load();
  await BoxState(seen: state.seen).save();
}
