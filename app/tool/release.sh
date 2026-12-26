#!/usr/bin/env bash
# Builds the Play Store bundle (.aab), with the two settings that go into
# the app at build time (see app/lib/config.dart):
#   SUPPORT_EMAIL  where feedback goes (shown on the feedback screen)
#   PRIVACY_URL    the public privacy policy (opened from Settings)
#   WEATHER_TILES_URL  the world weather files (weer/), e.g.
#                  https://<name>.b-cdn.net
#   SYNC_URL       optional: the household sync (sync/edge.ts), e.g.
#                  https://<script>.b-cdn.net. Empty: no sync in the app.
# Needs app/android/key.properties (internal notes, step 4).
# Two parts: tool/release_check.sh checks and tests (shared with the iOS
# build, .github/workflows/ios.yml), then this script builds.
#
#   SUPPORT_EMAIL=... PRIVACY_URL=https://... BUILD_NAME=1.0.0 BUILD_NUMBER=10 tool/release.sh
set -euo pipefail
cd "$(dirname "$0")/.."

: "${BUILD_NAME:?Zet BUILD_NAME, bijvoorbeeld 1.0.0}"
: "${BUILD_NUMBER:?Zet BUILD_NUMBER, bijvoorbeeld 10 (elke upload hoger)}"
# Cycle 3, group E (angle 46): a typo in the manual run of release-bundel
# (" 65", "v65", "1.0.11") used to fail only at the very end, after the
# whole test gate. Google Play takes a whole number from 1 to 2100000000.
if ! printf '%s' "$BUILD_NUMBER" | grep -Eq '^[1-9][0-9]{0,9}$' ||
  [ "$BUILD_NUMBER" -gt 2100000000 ]; then
  echo "BUILD_NUMBER '$BUILD_NUMBER' klopt niet: een heel getal van 1 tot 2100000000, één hoger dan de vorige upload." >&2
  exit 1
fi
if ! printf '%s' "$BUILD_NAME" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+(-proef[0-9]+)?$'; then
  echo "BUILD_NAME '$BUILD_NAME' klopt niet: bijvoorbeeld 1.0.11 (of 1.0.11-proef3 voor een testversie)." >&2
  exit 1
fi
# Cycle 3, group Z (angle 254): the version against what was uploaded
# before (app/versies.txt) and against kWhatsNewVersion, before the long
# test gate: a number that was used, or the old default 1.0.0, stops here.
python3 -I -B tool/versie_check.py --platform android \
  --name "$BUILD_NAME" --number "$BUILD_NUMBER"
if [ ! -f android/key.properties ]; then
  echo "android/key.properties ontbreekt (internal notes, stap 4)." >&2
  exit 1
fi

# Review 6, §11.1: a build for the closed test with a short trial, so the
# testers see the trial end (lib/data/access.dart, TEST_TRIAL_DAYS). Only
# through the version name, so the build shows what it is: BUILD_NAME ending
# in "-proef3" (1 to 20 days). A release tag (v1.0.15-69) can never give
# that name, and the variable alone is refused: no production build gets a
# short trial by accident. Never promote such a build to production.
if [ -n "${TEST_TRIAL_DAYS:-}" ]; then
  echo "TEST_TRIAL_DAYS mag niet los gezet worden. Voor een testversie met een korte proef: BUILD_NAME=<volgende versie>-proef3, bijvoorbeeld 1.0.15-proef3 (internal notes, stap 13b)." >&2
  exit 1
fi
TRIAL_DEFINE=()
case "$BUILD_NAME" in
  *-proef[1-9]|*-proef1[0-9]|*-proef20)
    TRIAL_DEFINE=(--dart-define=TEST_TRIAL_DAYS="${BUILD_NAME##*-proef}")
    echo "LET OP: testversie met een proef van ${BUILD_NAME##*-proef} dagen. Alleen voor de gesloten test, nooit naar productie." >&2
    ;;
  *proef*)
    echo "BUILD_NAME '$BUILD_NAME' klopt niet. Een testversie met een korte proef eindigt op -proef1 tot -proef20." >&2
    exit 1
    ;;
esac

# Linking a meter or inverter (lib/config.dart, kDeviceLink) has its own
# build switch since 18 November 2026: DEVICE_LINK=1. It used to ride on
# the short trial above. No build for testers or a shop sets it until
# the owner has called step 2 of internal notes
# done (in code since c5pkg8; the iOS workflow has the input device_link).
# K9: once linking is public (kDeviceLinkForAll = true in lib/config.dart)
# the store build needs no DEVICE_LINK: Dart, the Gradle file and the iOS
# files follow that one line (internal notes).
LINK_DEFINE=()
case "${DEVICE_LINK:-}" in
  ""|0) ;;
  1)
    # P032-0: also the Android side (plain HTTP in the home wifi and the
    # multicast permission; android/app/build.gradle.kts).
    LINK_DEFINE=(--dart-define=DEVICE_LINK=true --android-project-arg=deviceLink=true)
    echo "LET OP: deze bouw bevat koppelen (proef). Niet naar de winkel, en naar testers pas na stap 2 van het koppeladvies." >&2
    ;;
  *)
    echo "DEVICE_LINK mag alleen 1 zijn (of leeg)." >&2
    exit 1
    ;;
esac

# First the gate (review 6, §1.6 and §21.1): the settings, flutter analyze
# and the tests in two time zones. The iOS build runs the same script.
# Exactly the tested package versions (review 11).
flutter pub get --enforce-lockfile
# GATE_DONE=1 (only release-bundel.yml, whose job "controle" ran the whole
# gate on this commit, in two halves): check the settings, not the tests.
if [ "${GATE_DONE:-}" = 1 ]; then
  export RELEASE_CHECK_SETTINGS_ONLY=1
fi
tool/release_check.sh
flutter build appbundle --release \
  --build-name="$BUILD_NAME" --build-number="$BUILD_NUMBER" \
  --dart-define=SUPPORT_EMAIL="$SUPPORT_EMAIL" \
  --dart-define=PRIVACY_URL="$PRIVACY_URL" \
  --dart-define=WEATHER_TILES_URL="$WEATHER_TILES_URL" \
  --dart-define=SYNC_URL="${SYNC_URL:-}" \
  ${TRIAL_DEFINE[@]+"${TRIAL_DEFINE[@]}"} \
  ${LINK_DEFINE[@]+"${LINK_DEFINE[@]}"}
echo "Klaar: build/app/outputs/bundle/release/app-release.aab"
