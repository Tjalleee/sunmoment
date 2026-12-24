# sunmoment_os

SunMoment's own Android plugin (product decision of 14 December 2026, see
`internal notes`): on Android the app
uses only the encryption of the system, as it already did on iOS.

- `app.sunmoment/crypto`: AES-256-GCM (`nonce | ciphertext | tag`),
  HMAC-SHA-256, SHA-256 and secure random bytes, with `javax.crypto`,
  `java.security` and `SecureRandom`. Same bytes as CryptoKit on iOS and the
  Dart `cryptography` package (the test vectors in
  `app/test/sync_crypto_test.dart` and `android/src/test`).
- `app.sunmoment/http`: the app's own requests through
  `HttpURLConnection`, so HTTPS is Android's own TLS.

It is a plugin, not code in `MainActivity`, because only plugins are
registered in the background engine that runs the morning plan.
