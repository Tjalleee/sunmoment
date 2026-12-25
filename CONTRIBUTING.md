# Contributing

Thank you for wanting to help.

## Report a problem or an idea

You need no code for this. Issues are public: leave out your address, codes
and keys. There is a form for each of these:

- **A bug:** say which phone, which version of the app, what you did and what
  you saw.
- **A wrong or missing rule or tariff for your country:** say what it should
  be, with a link to an official page.
- **A text or translation that reads badly:** say what you would write.

And two that are not for an issue:

- **A security problem:** see `SECURITY.md`.
- **A question about using the app:** see
  https://sunmoment.earth/en/questions/ first.

## Licence of contributions

By contributing you agree that your contribution is licensed under the same
terms as this repository: the Functional Source License, Version 1.1, ALv2
Future License (FSL-1.1-ALv2, see `LICENSE`), including its later Apache 2.0
licence.

## Developer Certificate of Origin (DCO)

Every commit must be signed off. With the sign-off you certify the Developer
Certificate of Origin, version 1.1 (https://developercertificate.org/):

    Developer Certificate of Origin
    Version 1.1

    Copyright (C) 2004, 2006 The Linux Foundation and its contributors.

    Everyone is permitted to copy and distribute verbatim copies of this
    license document, but changing it is not allowed.


    Developer's Certificate of Origin 1.1

    By making a contribution to this project, I certify that:

    (a) The contribution was created in whole or in part by me and I
        have the right to submit it under the open source license
        indicated in the file; or

    (b) The contribution is based upon previous work that, to the best
        of my knowledge, is covered under an appropriate open source
        license and I have the right under that license to submit that
        work with modifications, whether created in whole or in part
        by me, under the same open source license (unless I am
        permitted to submit under a different license), as indicated
        in the file; or

    (c) The contribution was provided directly to me by some other
        person who certified (a), (b) or (c) and I have not modified
        it.

    (d) I understand and agree that this project and the contribution
        are public and that a record of the contribution (including all
        personal information I submit with it, including my sign-off) is
        maintained indefinitely and may be redistributed consistent with
        this project or the open source license(s) involved.

Sign off with `git commit -s`. This adds a line to the commit message:

    Signed-off-by: Your Name <your address>

Use your real name and an address where you can be reached. Commits without
a sign-off cannot be merged.

## Before you open a pull request

- Large change? Open an issue first, so no work is wasted.
- Run `flutter analyze lib test` and `flutter test` in `app/`.
- Run the Python tool tests: `python3 -I -B app/tool/tool_tests.py`.
- A change in behaviour comes with a test that fails without it.
- Keep a change small and say why it is needed. Do not run `dart format` on
  existing files: it hides the real change.
- This repository is a copy of the one we work in. An accepted change goes
  into that one first and comes back here with the next update.
- Do not add data of third parties without a licence that allows it; credit
  every source in `NOTICE`.
- Never commit keys, keystores, passwords or personal data.

## Texts and translations

- The texts are in `app/lib/l10n/strings_<language>.dart`; English is the
  example. A new text needs all 23 languages; say in the pull request which
  ones still need a native reader.
- Use plain, short and friendly words. Promise no amounts of money.
- Afterwards run `python3 -I -B app/tool/l10n_arb.py --write`; it renews
  `app/l10n_arb/`, which is never edited by hand.

## Rules per country

- The rules are in `app/regels/*.json`. Every rule names an official source
  with a link and the day it was read (`checked`). No source, no rule.
- Afterwards run `python3 -I -B app/tool/regelboek.py --write`; it checks
  the rules and renews `app/lib/data/regelboek_gen.dart`, which is never
  edited by hand. Its messages are in Dutch.

## Trademarks

Contributions do not change `TRADEMARKS.md`: the SunMoment name and logo are
not covered by the licence.
