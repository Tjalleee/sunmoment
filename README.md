# SunMoment

SunMoment tells you when to run the washing machine, the dishwasher or
another appliance on your own solar power or at the cheapest hours. It is a
Flutter app for Android and iOS, in 23 languages.

- It gives advice: you start the machine yourself, or set its timer. The app
  switches nothing on or off.
- No account and no tracking. Your phone does the calculations;
  https://sunmoment.earth/privacy/en/ says what is sent, and why.
- It knows rules and tariffs of many countries, each with its source:
  https://sunmoment.earth/en/solar-rules-by-country/

The app itself is on Google Play and in the App Store; https://sunmoment.earth/
tells what it does. This repository holds its source code, so that anyone can
read how the advice is made.

The folder `newsletter/` is separate from the app: the code behind the
newsletter sign-up on the website, which stores addresses encrypted.

**Here for...**

- **the calculations?** Start in `app/lib/core/`: `solar_position.dart` (where
  the sun is), `pv_model.dart` (what the panels make of it), `day_plan.dart`
  (when to start what).
- **a wrong rule, a clumsy text or a bug?** Open an issue; you need no code
  for that. There is a form for each.
- **a question about using the app?** See
  https://sunmoment.earth/en/questions/

## Licence

Copyright 2026 SunMoment.

- Licensor: SunMoment
- Licensed Work: SunMoment
- Licence: Functional Source License, Version 1.1, ALv2 Future License
  (FSL-1.1-ALv2), see `LICENSE`. You may use, change and share the code for
  any purpose except a Competing Use. Two years after a version is
  published, that version is also available under the Apache License 2.0.
  This is "fair source": the code is public, but it is not an "open source"
  licence as the Open Source Initiative defines it.
- Third-party data and its credits: see `NOTICE`.
- The SunMoment name and logo are not covered by the licence: see
  `TRADEMARKS.md`.

## Building

You need Flutter (the version is in `.flutter-version`) and, for the scripts
in `app/tool/`, Python 3. No key or account is needed.

    cd app
    flutter pub get --enforce-lockfile
    flutter run

`flutter run` needs a phone or an emulator; `flutter doctor` tells what is
missing on your computer. For an iPhone you need a Mac with Xcode.

Store builds need signing keys and build settings that are not part of this
repository.

## Testing

    cd app
    flutter analyze lib test
    TZ=Europe/Amsterdam flutter test

- The whole suite takes a while. `flutter test test/regelboek_test.dart` runs
  one file; `flutter test -x slow` leaves out the longest one.
- The tests tagged `golden` compare pictures. They only run on Amsterdam's
  clock with the right fonts, and skip otherwise.
- Some tests need files that are not in this repository (internal notes,
  fixtures with an unclear licence); they are skipped.
- No solar inverter or smart meter at hand? `python3 -I tool/device_sim.py`
  answers like a few of them on your own network.

## Where is what

| Folder | What |
|---|---|
| `app/lib/core/` | the calculations: planner, sun, prices, tariffs |
| `app/lib/data/` | storage and data sources |
| `app/lib/devices/` | reading a linked meter, inverter or battery (only reads) |
| `app/lib/sync/` | sharing the log in a household, encrypted |
| `app/lib/background/` | notifications and work in the background |
| `app/lib/ui/` | the screens |
| `app/lib/l10n/` | all texts, in 23 languages |
| `app/lib/config.dart` | the switches for features that are on or off |
| `app/regels/` | the rule book: feed-in, tariffs and holidays per country, each with its source |
| `app/tool/` | scripts that check and generate files |

## Contributing

See `CONTRIBUTING.md`. Every commit needs a DCO sign-off. A wrong rule for
your country or a clumsy translation is a good first thing to fix.

A security problem? Not in an issue: see `SECURITY.md`.
