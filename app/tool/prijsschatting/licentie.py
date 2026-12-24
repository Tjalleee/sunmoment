"""Licence ("lic") and provenance ("herkomst") blocks of every published
file of the price estimate: prijs/v1/schatting/<ZONE>/<day>.json (the
forecast ahead outside Europe) and prijs/v1/schatting/kwaliteit.json.

24 December 2026: Energinet and SMARD are no longer sources here. The
European estimate they fed is gone: Energinet's day-ahead prices are not
under its open licence (case EDSC0001029; bronnen.py). The required
credits below are those of the remaining sources.

Our output is licensed CC BY 4.0, maker SunMoment. This follows the
legal review internal notes
(23-12-2026): section 1.0 (CC BY 4.0 of Energinet, SMARD and the
Electricity Authority: every shared copy, also adapted, keeps per
section 3(a)(1) the creator's credit, a notice that refers to the
licence with its URI, a notice that refers to the disclaimer of
warranties, a URI to the material, and says it was modified; section
2(a)(6): no suggestion of endorsement; section 2(a)(5)(B): no extra
restrictions on the sources' data), section 1.5 (AEMO: "any purpose,
provided that AEMO is clearly and accurately attributed as the source",
and no implication that AEMO endorses "figures derived from the
material"), section 1.7 (IESO) and sections 1.9 and 1.11 (the missing
licence link in the files). Every file says it is adapted, that no
source endorses it, and carries each source's required credit with its
licence link. The app ignores these fields (it reads only
the price fields), so they can grow without breaking old app versions.

Required credits (internal notes):
- AEMO: clearly and accurately attributed, no implication that AEMO
  endorses the app or figures derived from its material (written answer
  6-12-2026; https://www.aemo.com.au/privacy-and-legal-notices/copyright-permissions).
- Electricity Authority: CC BY 4.0, "as long as you attribute it to the
  Electricity Authority" (https://www.ea.govt.nz/copyright-disclaimer-transparency/;
  internal notes), and the
  written answers of 6/7-12-2026 ("spot prices are not restricted
  material"; "Yes and yes" for a paid app).
- IESO: the copyright notice of the IESO Terms of Use on all
  reproductions (https://www.ieso.ca/Terms-of-Use, read 23-12-2026):
  "Subject to these Terms of Use and provided that the following is
  included on all reproductions: Copyright © 2004-2026 Independent
  Electricity System Operator, all rights reserved. This information is
  subject to the Terms of Use set out in the IESO's website (www.ieso.ca)".
"""

from __future__ import annotations

import datetime as dt
import os

from . import bronnen

UTC = dt.timezone.utc

LICENCE_ID = "CC-BY-4.0"
LICENCE_NAME = "CC BY 4.0"
LICENCE_URL = "https://creativecommons.org/licenses/by/4.0/"
MAKER = "SunMoment"
MAKER_URL = "https://sunmoment.earth"

# The IESO notice, word for word as its Terms of Use ask (URL above).
IESO_COPYRIGHT = ("Copyright © 2004-2026 Independent Electricity System Operator, all rights "
                  "reserved. This information is subject to the Terms of Use set out in the "
                  "IESO's website (www.ieso.ca)")

# key -> name, site, licence, required credit line, hosts (for the input
# digest), terms URL.
SOURCES = {
    "aemo": {
        "naam": "AEMO", "url": "https://nemweb.com.au",
        # Not CC BY: AEMO's own permission (written answer CS0051328,
        # 6-12-2026); the copyright page could not be archived (legal
        # review section 1.5).
        "licentie": "AEMO material, any purpose with attribution to AEMO",
        "licentie_url": "https://www.aemo.com.au/privacy-and-legal-notices/copyright-permissions",
        "vermelding": ("Source: AEMO (Australian Energy Market Operator), nemweb.com.au; "
                       "modified. AEMO endorses neither this app nor these figures."),
        "garantie": "AEMO gives no warranty for its data.",
        "voorwaarden": "https://www.aemo.com.au/privacy-and-legal-notices/copyright-permissions",
        "hosts": ("nemweb.com.au",),
    },
    "ea": {
        "naam": "Electricity Authority", "url": "https://www.emi.ea.govt.nz",
        "licentie": "CC-BY-4.0", "licentie_url": LICENCE_URL,
        "vermelding": ("Source: Electricity Authority, Electricity Market Information (EMI), "
                       "www.emi.ea.govt.nz, used under CC BY 4.0 (" + LICENCE_URL + "); modified"),
        "garantie": "The Electricity Authority accepts no liability for the accuracy of its data.",
        "voorwaarden": "https://www.ea.govt.nz/copyright-disclaimer-transparency/",
        "hosts": ("www.emi.ea.govt.nz", "emidatasets.blob.core.windows.net"),
    },
    "ieso": {
        "naam": "IESO", "url": "https://www.ieso.ca",
        "licentie": "IESO Terms of Use; public data, written answer 7-12-2026",
        "licentie_url": "https://www.ieso.ca/Terms-of-Use",
        "vermelding": "Source: IESO (reports-public.ieso.ca); modified. " + IESO_COPYRIGHT,
        "garantie": "The IESO gives no warranty for its data (IESO Terms of Use).",
        "voorwaarden": "https://www.ieso.ca/Terms-of-Use",
        "hosts": ("reports-public.ieso.ca",),
    },
}

NOT_USED = ("no exchange prices of the estimated zone or of any zone without an open "
            "licence (no EPEX, Nord Pool, EEX, ENTSO-E, Energy-Charts or Energinet "
            "day-ahead prices), no gas price index, no NED")


def lic_block(keys, samenvatting: str | None = None) -> dict:
    """The "lic" block: CC BY 4.0 for our output, maker, adapted, no
    endorsement, and the required credit of every source in [keys].
    [samenvatting]: the one-line Dutch licence text of the legal review
    (section 1.9: vooruit.Market.licence), with the
    licence link; first in the block when given."""
    keys = list(dict.fromkeys(keys))
    ns = [SOURCES[k]["naam"] for k in keys]
    if not ns:
        # No source behind any number (e.g. every market stopped): our
        # own licence only, nothing to credit.
        return {
            **({"samenvatting": samenvatting} if samenvatting else {}),
            "licentie": LICENCE_ID, "naam": LICENCE_NAME, "url": LICENCE_URL,
            "maker": MAKER, "maker_url": MAKER_URL, "bewerkt": True,
            "tekst": f"By {MAKER}, licensed {LICENCE_NAME} ({LICENCE_URL}). No third-party data.",
            "geen_goedkeuring": "No third party endorses, checks or guarantees this file.",
            "bronvermelding": [],
            "geen_garantie": "Provided as is, without any warranty (CC BY 4.0, section 5).",
            "bronnen_eigen_licentie": "No third-party data in this file.",
        }
    names = ns[0] if len(ns) == 1 else ", ".join(ns[:-1]) + " and " + ns[-1]
    return {
        **({"samenvatting": samenvatting} if samenvatting else {}),
        "licentie": LICENCE_ID,
        "naam": LICENCE_NAME,
        "url": LICENCE_URL,
        "maker": MAKER,
        "maker_url": MAKER_URL,
        "bewerkt": True,
        "tekst": (f"Estimate by {MAKER}, licensed {LICENCE_NAME} ({LICENCE_URL}). Made from "
                  f"data of {names}, which we modified (an estimate, not a market price)."),
        "geen_goedkeuring": (f"{names} do not endorse, check or guarantee this estimate or "
                             f"{MAKER}." if len(keys) > 1 else
                             f"{names} does not endorse, check or guarantee this estimate or "
                             f"{MAKER}."),
        "bronvermelding": [SOURCES[k]["vermelding"] for k in keys],
        "geen_garantie": ("Provided as is, without any warranty (CC BY 4.0, section 5); not "
                          "the price of your contract. "
                          + " ".join(SOURCES[k]["garantie"] for k in keys)),
        # CC BY 4.0 2(a)(5)(B) and 2(a)(1): our licence covers our own
        # contribution; it adds no restriction to the sources' data, which
        # anyone may use under the sources' own terms.
        "bronnen_eigen_licentie": ("Each source's data stays under that source's own licence "
                                   "or terms (see herkomst.bronnen); this licence adds no "
                                   "restriction to it."),
    }


def herkomst_block(kind: str, method: str, sources: list[dict], made: dt.datetime,
                   code: str | None = None) -> dict:
    """The "herkomst" block (legal review 23-12-2026, section 2.5).
    [sources]: dicts with "key" (in [SOURCES]), "datasets" and "gebruik".
    The input digest covers this run's fetches from those sources' hosts
    ([bronnen.input_digest])."""
    hosts = [h for s in sources for h in SOURCES[s["key"]]["hosts"]]
    out_sources = []
    for s in sources:
        src = SOURCES[s["key"]]
        out_sources.append({
            "naam": src["naam"], "url": src["url"],
            "datasets": list(s.get("datasets", [])),
            "licentie": src["licentie"], "licentie_url": src["licentie_url"],
            "voorwaarden": src["voorwaarden"],
            "bewerkt": True,
            "gebruik": s.get("gebruik", ""),
        })
    return {
        "soort": kind,
        "maker": MAKER,
        "licentie": LICENCE_ID,
        "licentie_url": LICENCE_URL,
        "bronnen": out_sources,
        "invoer": bronnen.input_digest(hosts),
        "niet_gebruikt": NOT_USED,
        "code": code or os.environ.get("GITHUB_SHA") or None,
        "methode": method,
        "gemaakt": made.astimezone(UTC).strftime("%Y-%m-%dT%H:%M:%SZ"),
    }
