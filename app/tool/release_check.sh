#!/usr/bin/env bash
# The gate before every release build, Android and iOS (review 6, §1.6 and
# §21.1): the same checks for both, so no build goes out untested or
# without the settings the app cannot work without.
#   1. the settings that go into the app at build time (app/lib/config.dart):
#        SUPPORT_EMAIL      where feedback goes
#        PRIVACY_URL        the public privacy policy, https://
#        WEATHER_TILES_URL  the world weather files (weer/), https://. iOS
#                           has no other weather source: a build without
#                           it never shows a forecast.
#        SYNC_URL           optional: the household sync, https:// or empty
#   2. the rule book: tool/regelboek.py --check (sources, dates, tables),
#      the generated files (ARB export, in-app questions, widget keys)
#      and flutter analyze
#   3. all tests in Europe/Amsterdam, with the golden screens REQUIRED
#      (GOLDENS_REQUIRED=1: they fail instead of skipping themselves when
#      the fonts are missing; on Ubuntu: fonts-dejavu-core)
#   4. all tests again in UTC, without the goldens (the planner depends on
#      local time and daylight saving)
# RELEASE_CHECK_ZONE (Europe/Amsterdam or UTC) runs only that half of 3 and
# 4: ios.yml runs both halves next to each other (one after the other they
# took three and a half of the four hours, 26 December 2026).
# Used by tool/release.sh (Android) and .github/workflows/ios.yml (first
# job, on Linux). Builds nothing.
#
#   SUPPORT_EMAIL=... PRIVACY_URL=https://... WEATHER_TILES_URL=https://... tool/release_check.sh
set -euo pipefail
cd "$(dirname "$0")/.."

ZONE="${RELEASE_CHECK_ZONE:-}"
case "$ZONE" in
  ''|Europe/Amsterdam|UTC) ;;
  *) echo "RELEASE_CHECK_ZONE mag alleen Europe/Amsterdam of UTC zijn (of leeg)." >&2; exit 1 ;;
esac

: "${SUPPORT_EMAIL:?Zet SUPPORT_EMAIL: het e-mailadres voor feedback}"
: "${PRIVACY_URL:?Zet PRIVACY_URL: de openbare link naar de privacyverklaring}"
: "${WEATHER_TILES_URL:?Zet WEATHER_TILES_URL: de link naar de wereldweerbestanden}"
case "$WEATHER_TILES_URL" in
  https://*) ;;
  *) echo "WEATHER_TILES_URL moet met https:// beginnen." >&2; exit 1 ;;
esac
case "${SYNC_URL:-https://}" in
  https://*) ;;
  *) echo "SYNC_URL moet met https:// beginnen (of leeg zijn)." >&2; exit 1 ;;
esac
# 20 November 2026: PRIVACY_URL was the repository page on github.com, so
# every page link in the app (terms, privacy) gave a 404. The site is the
# GitHub Pages address, https://<name>.github.io/sunmoment-privacy/.
case "$PRIVACY_URL" in
  https://github.com/*)
    echo "PRIVACY_URL wijst naar de repository op github.com, niet naar de website. Gebruik het adres van de site: https://<naam>.github.io/sunmoment-privacy/" >&2
    exit 1 ;;
esac
case "$PRIVACY_URL" in
  https://*) ;;
  *) echo "PRIVACY_URL moet met https:// beginnen." >&2; exit 1 ;;
esac
# Cycle 3, group S (angle 188): a placeholder or typo went into the app
# unnoticed ("..." as in the usage line above, "jij@voorbeeld.nl", an
# address without "@"): the feedback screen shows it and fills it in as
# the recipient, so every feedback mail would bounce. Only the form is
# checked here; whether the mailbox is read stays the owner's check.
if ! printf '%s' "$SUPPORT_EMAIL" |
  grep -Eq '^[^@[:space:]<>"(),;:]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$'; then
  echo "SUPPORT_EMAIL '$SUPPORT_EMAIL' is geen e-mailadres (naam@domein.tld)." >&2
  exit 1
fi
for value in "$SUPPORT_EMAIL" "$PRIVACY_URL" "$WEATHER_TILES_URL" "${SYNC_URL:-}"; do
  case "$value" in
    *example.*|*voorbeeld*|*'<'*|*'>'*|*'...'*|*'…'*|*[[:space:]]*)
      echo "'$value' ziet eruit als een voorbeeld of plaatshouder, niet als het echte adres." >&2
      exit 1 ;;
  esac
done
# Tests only (test/invalshoeken_groep_s_test.dart): stop after the settings.
if [ "${RELEASE_CHECK_SETTINGS_ONLY:-}" = 1 ]; then
  echo "Instellingen goed."
  exit 0
fi

# The rule book (app/regels/*.json): every rule has a source and dates, and
# the Dart tables are current. Rules past their review day are listed
# ("NAKIJKEN"); six months after that day the app hides their amount or
# hours by itself (internal notes).
python3 -I tool/regelboek.py --check

# Cycle 3, group E (angle 46): the generated files the app ships with are
# current. Until the CI jobs run on every push again (werklijst, 1
# December) this gate is the only place that checks them before a build:
# the ARB export (l10n_arb), the in-app questions from internal notes (faq_gen)
# and the widget keys Kotlin and Swift read (widget_keys_check).
python3 -I -B tool/l10n_arb.py --check
python3 -I -B tool/faq_gen.py --check
python3 -I -B tool/widget_keys_check.py
# Cycle 3, group Z (angle 259): no build while a legal text (privacy,
# terms, delete page) changed without an entry in internal notes
# versies.json (date, what changed, important or not).
python3 -I -B tool/juridisch_versie.py --check

flutter analyze
# The tests check clock times in the roofs' own zone (CET/CEST).
if [ "$ZONE" != UTC ]; then
  TZ=Europe/Amsterdam GOLDENS_REQUIRED=1 flutter test
fi
if [ "$ZONE" != Europe/Amsterdam ]; then
  TZ=UTC flutter test --exclude-tags golden
fi
echo "Controle klaar: instellingen, analyze en tests (${ZONE:-Amsterdam en UTC}) zijn goed."
