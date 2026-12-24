import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../core/appliance_spec.dart';

/// The icon of an appliance, the same on every screen: a built-in one's
/// [ApplianceSpec.icon], a plug for own appliances.
IconData applianceIcon(String id) =>
    ApplianceSpec.of(id)?.icon ?? Symbols.power;
