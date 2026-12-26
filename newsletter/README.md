# Newsletter sign-up without a newsletter service

The double opt-in sign-up form of [SunMoment](https://sunmoment.earth), as we
run it ourselves: one small PHP endpoint, no database, no cookies, no
captcha service and no tracking. The list is a set of encrypted lines in a
private GitHub repository; the web server can add to it but cannot read it.

This is the sign-up only. Sending the newsletter is not included.

## How it works

1. A visitor enters an address. The server sends one mail with a confirm
   link. Nothing is stored.
2. The link opens a page with a button. Only a click on that button (a POST)
   stores the address, because mail scanners open links by themselves.
3. An unsubscribe link (made by `unsubscribeUrl()` in `lib.php`) belongs in
   every newsletter you send, in the text and in the `List-Unsubscribe`
   header. It supports one-click unsubscribe (RFC 8058). The confirmation
   mail has no such link: there is nothing to unsubscribe from yet.

## Files

| File | What |
|---|---|
| `server/aanmelden.php` | the public endpoint ("aanmelden" is Dutch for "sign up") |
| `server/lib.php` | all the logic |
| `server/config.example.php` | the settings, without real values |
| `server/htaccess` | only `aanmelden.php` can be opened from outside |
| `server/teksten.example.json` | the words of the pages and the mail, in five languages |
| `assets/nieuwsbrief.js`, `assets/nieuwsbrief-pow.js` | the form without a reload, and the proof of work |
| `assets/form.example.html` | the form itself |
| `tools/nieuwsbrief_sleutel.py` | makes the key pair |
| `tools/nieuwsbrief_lijst.py` | reads the list, and erases an address on request |
| `test/` | the tests; they need no network |

Some names are Dutch, also in the links: `bevestig` is "confirm" and
`afmelden` is "unsubscribe".

## Set-up

You need PHP 8 with sodium, a web host that can send mail, and Python 3 with
PyNaCl on your own computer.

1. Make a **private** GitHub repository with at least one commit, and a
   fine-grained token for only that repository with only the permission
   "Contents: Read and write".
2. Make the keys: `python3 tools/nieuwsbrief_sleutel.py ~/newsletter-key.txt`.
   The public key goes into the config. The private key never goes onto the
   web server.
3. Copy `server/config.example.php` to `newsletter-private/config.php` **next
   to** the web root, not in it, and fill it in. Make it readable only for
   the web server's user, and make a writable folder for `tmp_dir`. Another
   place is possible with the environment variable `NEWSLETTER_CONFIG`.
4. Copy `aanmelden.php` and `lib.php` to `/nieuwsbrief/` in the web root,
   `htaccess` as `.htaccess`, and `teksten.example.json` as `teksten.json`
   with your own names, addresses (`base` and `home`) and words. The pages
   use `/assets/site.css`. Not on Apache? Then block every file in that
   folder except `aanmelden.php` yourself.
5. Put the two scripts in `/assets/` and the form in your page. Hide the
   honeypot field off screen:
   `.nb-hp { position: absolute; left: -10000px; }`.
6. With a Content Security Policy, allow `connect-src 'self'`,
   `form-action 'self'`, `worker-src 'self'` and, if you require Trusted
   Types, `trusted-types newsletter-pow`.
7. Check that `/nieuwsbrief/lib.php` gives an error (403 or 404) and that
   `/nieuwsbrief/aanmelden.php?a=challenge` gives a line of JSON.

## Reading the list

    python3 tools/nieuwsbrief_lijst.py PATH-TO-CLONE --key ~/newsletter-key.txt

`--erase ADDRESS` shows which lines of one address would go; `--really`
removes them from the files. The git history keeps the old versions until
you replace it.

## Security design

Nothing here depends on the code being secret; only on `secret`, the GitHub
token and the private key.

- **Links** are signed with HMAC-SHA-256, with a separate purpose per kind of
  link. A confirm link works for 7 days. An unsubscribe link does not expire.
- **The address in a link** is encrypted (libsodium secretbox), so the
  access log of the web server holds no readable address.
- **The list** is encrypted with a public key (libsodium sealed boxes). A
  leaked web server or token does not reveal the addresses on it.
- **Abuse**: a honeypot field, a signed time (at least 3 seconds), a proof
  of work of which each answer works once, and limits per connection (IPv4
  address or IPv6 /64), per mailbox and for all mail together.
- **Privacy**: no IP address is stored, only a keyed hash that is removed
  after about an hour. An address over its limit gets the same answer as a
  normal sign-up.
- **The endpoint** never shows an error message of PHP or GitHub.

## Limits you should know

- Whoever has the token can delete lines, and with the public key also add
  them. The lines are secret, not signed.
- Without a writable `tmp_dir` the limits do not work: the code then prefers
  a sign-up over a refusal. Check that files appear in it.
- The limits use `REMOTE_ADDR`. Behind a proxy that hides the address of
  the visitor, all visitors share one limit.
- A botnet can use up the daily total (`limit_global_day`) and so block new
  sign-ups for a day. Keep that total below the mail limit of your host.
- An unsubscribe is stored at most five times per address per day.
- `mail()` depends on your host: set up SPF, DKIM and DMARC.
- GitHub is the store, so confirming needs GitHub to be reachable; otherwise
  the visitor is asked to try the same link again later.

## Tests

    php test/nieuwsbrief_test.php
    python3 -B test/nieuwsbrief_test.py

## Found a leak?

Please do not open an issue: issues are public. See `SECURITY.md` in the
root of this repository for how to reach us. Tell us what someone could
do with it, what they need for that, and the steps to see it happen. Test
only on your own copy, not on our website.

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
- The SunMoment name and logo are not covered by the licence.
