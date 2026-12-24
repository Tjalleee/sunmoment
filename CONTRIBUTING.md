# Contributing

Thank you for wanting to help.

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

- Run `flutter analyze lib test` and `flutter test` in `app/`.
- Run the Python tool tests:
  `python3 -I -B -m unittest discover -s app/tool -p '*_test.py'`.
- Keep a change small and say why it is needed.
- Do not add data of third parties without a licence that allows it; credit
  every source in `NOTICE`.
- Never commit keys, keystores, passwords or personal data.

## Trademarks

Contributions do not change `TRADEMARKS.md`: the SunMoment name and logo are
not covered by the licence.
