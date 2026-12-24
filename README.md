# SunMoment

SunMoment tells you when to run the washing machine, the dishwasher or
another appliance on your own solar power or at the cheapest hours. It is a
Flutter app for Android and iOS.

This repository holds the source code of the app.

## Licence

Copyright 2026 SunMoment.

- Licensor: SunMoment
- Licensed Work: SunMoment
- Licence: Functional Source License, Version 1.1, ALv2 Future License
  (FSL-1.1-ALv2), see `LICENSE`. You may use, change and share the code for
  any purpose except a Competing Use. Two years after a version is
  published, that version is also available under the Apache License 2.0.
- Third-party data and its credits: see `NOTICE`.
- The SunMoment name and logo are not covered by the licence: see
  `TRADEMARKS.md`.

## Building

    cd app
    flutter pub get
    flutter analyze lib test
    flutter test

The Flutter version is in `.flutter-version`. Store builds need signing keys
and build settings that are not part of this repository.

Some tests need files that are not in this repository (internal notes,
fixtures with an unclear licence); they are skipped.

## Contributing

See `CONTRIBUTING.md`. Every commit needs a DCO sign-off.
