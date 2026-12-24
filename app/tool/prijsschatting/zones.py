"""The European zones of the price estimate, all NOT made since
24 December 2026.

The European estimate learned from Energinet's day-ahead prices (DE,
DK1, DK2, NO2, SE3, SE4 as labels and inputs). Energinet wrote (case
EDSC0001029) that its dataset "Day-Ahead Prices" is excluded from its
open licence, so those prices may not be used, and there is no other
licensed price to learn from (internal notes). The zones stay
listed so that kwaliteit.json says for each one that it is not
published, and why; the app fails closed on that.

LU is not here: it is part of the DE-LU bidding zone.
"""

from __future__ import annotations

ESTIMATE_ZONES = ("NL", "BE", "AT", "CH", "CZ", "PL", "FR", "SK",
                  "HU", "SI", "IT_NORD", "ES", "PT")

# The day the European estimate stopped, for the texts.
STOPPED_SINCE = "2026-12-24"
