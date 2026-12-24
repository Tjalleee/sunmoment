/// SunMoment's Android plugin has no Dart API of its own: the app talks to
/// it over the channels `app.sunmoment/crypto` (lib/sync/crypto.dart) and
/// `app.sunmoment/http` (lib/data/os_http.dart), the same names and
/// messages as ios/Runner/AppDelegate.swift. As a plugin it is registered
/// in every Flutter engine, so also in the background (WorkManager) one.
library;
