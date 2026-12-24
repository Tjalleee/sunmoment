"""Fetchers for the price estimate. Only sources on the licence register
(internal notes) with "COMMERCIEEL OK", for the forecast ahead
outside Europe (vooruit.py): IESO (Ontario), the Electricity Authority
(New Zealand, EMI) and AEMO (Australia, NEMWEB).

24 December 2026: NO Energinet. Energinet wrote (case EDSC0001029) that
its dataset "Day-Ahead Prices" is on the list of datasets excluded from
its open licence; its terms page lists Day-Ahead Prices and Elspot Prices
there (internal notes). Product
decision: the price estimate must be legally sound. So every Energinet
input of the European estimate (the prices as labels and inputs, the
15-minute shape of DE, the Danish wind and solar forecasts) is gone, and
with it the European estimate itself: it had no other price to learn
from. Its SMARD and NED inputs went with it (no other user here). The
host is on [FORBIDDEN_HOSTS], so neither a fetch nor an old cached copy
can bring it back by mistake. Turn the European estimate on again only
with a licensed price source, written down in internal notes first
(git history holds the old model: dataset.py, model.py, backtest.py).

Every download is cached below [cache_dir] (gitignored `.cache/`), one
file per request, so a backtest runs again without the network. Raw
third-party data is never committed.

Every request goes through [check_url]: only the hosts in [ALLOWED_HOSTS],
also after a redirect. Anything else raises [HostNotAllowed]; a new source
can never slip in by mistake. Every fetch (also from the cache) is noted in
[RUN_LOG] with its URL, SHA-256 and time: the internal run manifest
([run_manifest]) and the "herkomst" block of every output file come from
it.

Only the standard library is used here.
"""

from __future__ import annotations

import datetime as dt
import hashlib
import os
import time
import urllib.error
import urllib.parse
import urllib.request

UTC = dt.timezone.utc
# An honest User-Agent: the app and its website (no e-mail address).
AGENT = "SunMoment/1.0 (+https://sunmoment.earth; electricity price data and estimate)"

# The hosts the pipeline may fetch from, with the source, its licence and
# the version of its terms we checked (internal notes, "Licentiecheck
# prijsbronnen", 24-12-2026). Nothing else: no exchange (EPEX, Nord Pool,
# EEX, JEPX), no ENTSO-E prices, no Energy-Charts, no Energinet.
SOURCES = {
    "reports-public.ieso.ca": {
        "bron": "IESO", "licentie": "IESO Terms of Use + schriftelijk antwoord 7-12-2026",
        "voorwaarden": "https://www.ieso.ca/Terms-of-Use",
        "versie": "internal notes; opnieuw gelezen 24-12-2026"},
    "www.emi.ea.govt.nz": {
        "bron": "Electricity Authority (EMI)", "licentie": "CC-BY-4.0",
        "voorwaarden": "https://www.ea.govt.nz/copyright-disclaimer-transparency/",
        "versie": "internal notes; opnieuw gelezen 24-12-2026"},
    # EMI's dataset links redirect to its own blob storage.
    "emidatasets.blob.core.windows.net": {
        "bron": "Electricity Authority (EMI)", "licentie": "CC-BY-4.0",
        "voorwaarden": "https://www.ea.govt.nz/copyright-disclaimer-transparency/",
        "versie": "internal notes; opnieuw gelezen 24-12-2026"},
    "nemweb.com.au": {
        "bron": "AEMO (NEMWEB)", "licentie": "AEMO Copyright Permissions + schriftelijk antwoord 6-12-2026",
        "voorwaarden": "https://www.aemo.com.au/privacy-and-legal-notices/copyright-permissions",
        "versie": "AEMO Copyright Permissions, gelezen 23-12-2026 (pagina gaf op 24-12-2026 HTTP 403)"},
}
ALLOWED_HOSTS = frozenset(SOURCES)

# Defence in depth (legal review 23-12-2026, section 1.4): market data
# without a licence for us is refused by name too, also if a host of
# these were ever added to [SOURCES] by mistake, and also for a copy in
# the cache ([_cached_get] checks before reading it). Since 24-12-2026
# also Energinet's Energi Data Service (its day-ahead prices are not
# under its open licence) and NED (its terms forbid passing on derived
# data without permission; it was an internal input only).
FORBIDDEN_HOSTS = ("jepx.jp", "jepx.org", "caiso.com", "pjm.com", "emcsg.com",
                   "energy-charts.info", "energyzero.nl", "awattar", "tibber",
                   "transparency.entsoe.eu", "epexspot.com", "nordpoolgroup.com",
                   "eex.com", "eex-group.com", "energidataservice.dk", "ned.nl")


class HostNotAllowed(RuntimeError):
    """A URL outside [ALLOWED_HOSTS] or on [FORBIDDEN_HOSTS]."""


def check_url(url: str) -> str:
    """[url] when its host may be fetched, else [HostNotAllowed]. Only
    https, only the exact hosts of [ALLOWED_HOSTS], never a name on
    [FORBIDDEN_HOSTS]."""
    u = urllib.parse.urlsplit(url)
    host = (u.hostname or "").lower()
    if any(f in url.lower() for f in FORBIDDEN_HOSTS):
        raise HostNotAllowed(f"bron niet toegestaan (verboden lijst): {url}")
    if u.scheme != "https" or host not in ALLOWED_HOSTS:
        raise HostNotAllowed(f"bron niet toegestaan: {url}")
    return url


class _CheckedRedirect(urllib.request.HTTPRedirectHandler):
    """Follows a redirect only to an allowed host (EMI -> its blob store)."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        check_url(newurl)
        return super().redirect_request(req, fp, code, msg, headers, newurl)


_OPENER = urllib.request.build_opener(_CheckedRedirect)


def open_url(url: str, headers: dict | None = None, timeout: int = 120) -> bytes:
    """GET [url] (allowed hosts only, redirects checked) -> body."""
    check_url(url)
    req = urllib.request.Request(url, headers={"User-Agent": AGENT, **(headers or {})})
    with _OPENER.open(req, timeout=timeout) as res:
        return res.read()


# -- Run log (internal manifest; never published on the CDN) ---------------

RUN_LOG: list[dict] = []


def note_fetch(url: str, body: bytes, cached: bool, fetched: dt.datetime | None = None,
               sha256: str | None = None) -> None:
    """Notes one fetch for the run manifest. [sha256]: of the raw answer
    when [body] is only our compact copy of it."""
    host = (urllib.parse.urlsplit(url).hostname or "").lower()
    src = SOURCES.get(host, {})
    t = fetched or dt.datetime.now(UTC)
    RUN_LOG.append({
        "url": url,
        "host": host,
        "bron": src.get("bron"),
        "licentie": src.get("licentie"),
        "licentie_versie": src.get("versie"),
        "sha256": sha256 or hashlib.sha256(body).hexdigest(),
        "bytes": len(body),
        "opgehaald": t.astimezone(UTC).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "uit_cache": bool(cached),
    })


def run_manifest(made: dt.datetime, code: str | None = None) -> dict:
    """The internal manifest of this run: every URL, SHA-256, time and the
    licence version per source (a workflow artefact, not on the CDN)."""
    return {
        "soort": "intern runmanifest (niet publiceren)",
        "gemaakt": made.astimezone(UTC).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "code": code or os.environ.get("GITHUB_SHA") or None,
        "user_agent": AGENT,
        "bronnen": {h: SOURCES[h] for h in sorted({e["host"] for e in RUN_LOG} & ALLOWED_HOSTS)},
        "ophalingen": sorted(RUN_LOG, key=lambda e: (e["host"], e["url"])),
    }


def input_digest(hosts) -> dict:
    """SHA-256 over the (url, sha256) pairs of this run's fetches from
    [hosts], with the number of inputs and the newest fetch time: the
    "invoer" part of an output file's "herkomst" block."""
    hosts = set(hosts)
    rows = sorted({(e["url"], e["sha256"]) for e in RUN_LOG if e["host"] in hosts})
    h = hashlib.sha256()
    for url, sha in rows:
        h.update(f"{url}\t{sha}\n".encode())
    times = [e["opgehaald"] for e in RUN_LOG if e["host"] in hosts]
    return {"sha256": h.hexdigest(), "bestanden": len(rows),
            "opgehaald_tot": max(times) if times else None}


def cache_dir() -> str:
    d = os.environ.get("PRIJSSCHATTING_CACHE")
    if not d:
        here = os.path.dirname(os.path.abspath(__file__))
        d = os.path.join(here, "..", "..", "..", ".cache", "prijsschatting")
    d = os.path.abspath(d)
    os.makedirs(d, exist_ok=True)
    return d


def _cached_get(url: str, fresh: bool = False, tries: int = 6) -> bytes:
    # Before the cache: a host outside [ALLOWED_HOSTS] or on
    # [FORBIDDEN_HOSTS] is never read, not even an old cached copy.
    check_url(url)
    key = hashlib.sha256(url.encode()).hexdigest()[:32]
    path = os.path.join(cache_dir(), key)
    if not fresh and os.path.exists(path):
        with open(path, "rb") as fh:
            body = fh.read()
        note_fetch(url, body, True, dt.datetime.fromtimestamp(os.path.getmtime(path), UTC))
        return body
    for k in range(tries):
        try:
            body = open_url(url)
            break
        except HostNotAllowed:
            raise
        except urllib.error.HTTPError as e:
            if e.code == 404 or k == tries - 1:
                raise
            if e.code == 429:  # rate limit: wait clearly longer
                time.sleep(30 * (k + 1))
        except Exception:  # noqa: BLE001
            if k == tries - 1:
                raise
        time.sleep(3 * (k + 1))
    tmp = path + ".tmp"
    with open(tmp, "wb") as fh:
        fh.write(body)
    os.replace(tmp, path)
    note_fetch(url, body, False)
    return body
