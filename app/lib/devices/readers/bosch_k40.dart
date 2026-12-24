// BOSCH K 40 RF (21 December 2026, internal notes
// G-warmte-apparaten-hems.md §1): the Bosch / Buderus / IVT internet
// gateway K 40 RF | MX400 of a heat pump, over the maker's "Open Local
// API", read only.
// [P] github.com/bosch-home-comfort/api-docs, openapi/k40-local.yaml
// (version v16.00.01, Apache-2.0, read 21 Dec 2026):
//   "You can use the K 40 RF Local API to read data from your heating
//   system over your local network. For now, the API provides read-only
//   access and the resources available depend on your connected appliance
//   and system configuration."
//   servers: "https://{gatewayAddress}:9443"; security bearerAuth: "Access
//   token created through the gateway authentication service on port
//   9442."
//   GET /heatSources/compressor/powerElecActual "Get the compressor actual
//   electrical power." → {"id": …, "type": "floatValue", "writeable": 0,
//   "value": 65, "unitOfMeasure": "W"}
//   GET /heatSources/eHeater/powerElecActual "Get the actual power of the
//   electrical heater." (same form, W)
//   GET /heatSources/dhw/cylinderTemperature "Get the domestic hot water
//   cylinder temperature (middle/bottom)." → "value": 24.4,
//   "unitOfMeasure": "C", "state": [{"open": -32768}, {"short": 32768}]
//   NotFound: "The requested resource could not be found or is unavailable
//   on the connected installation."
// [P] developer.bosch-homecomfortgroup.com/developer/k40/open-local-api/
// and …/authentication/ (read 21 Dec 2026):
//   "You need physical access to the gateway once, to press its buttons.
//   Save the Login printed on the gateway label"; "Enter Pass from the same
//   label without hyphens (AbCd-EfGh becomes AbCdEfGh)"; "Push the WLAN and
//   Wireless buttons at the same time for 1 second. The LEDs blink blue.
//   Within 5 minutes, send this request": POST https://$GATEWAY_HOST:9442/
//   auth/token with grant_type=password, username, password, client_name
//   → {"access_token": …, "token_type": "Bearer", "scope":
//   "open_api.read"}; "If you get 412 physical_proximity_unproven, push the
//   buttons again and retry."
//   "Tokens don't expire. Revoke a token before you stop using it."; "If
//   the gateway reaches its token limit (507), revoke an unused token."
//   "The gateway certificate identifies the device by ID. The examples skip
//   certificate verification with --insecure".
// The label password (product decision, 21 Dec 2026): typed once, sent once
// in the token request, never stored; only the token is kept (secure
// storage, with the certificate's pin after the first read: lan_tls.dart).
// What the app reads: the electrical power of the compressor plus the
// electric heater (heatPumpW) and the hot-water temperature (dhwTempC).
// A resource the installation does not have (404) is left out. Only GET;
// the one POST is the token request above. Not done (yet): revoking the
// token on unlink (also a POST).
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../lan_tls.dart';

/// The data API (servers in k40-local.yaml).
const kBoschDataPort = 9443;

/// The token service (developer portal, "Create an access token").
const kBoschTokenPort = 9442;

/// The app's name on the gateway's token list (`client_name`).
const kBoschClientName = 'SunMoment';

/// The sensor states the docs list for a cylinder temperature.
const _boschSensorFault = [-32768.0, 32768.0];

/// The outcome of one token request.
sealed class BoschTokenStep {
  const BoschTokenStep();
}

/// 412 physical_proximity_unproven: the buttons were not pressed (yet).
class BoschPressButtons extends BoschTokenStep {
  const BoschPressButtons();
}

class BoschToken extends BoschTokenStep {
  final String token;
  const BoschToken(this.token);
}

/// One POST /auth/token with the label's Login and Pass (hyphens taken
/// out, as the docs say). Throws [DeviceException]: a wrong label
/// (401/403) is [DeviceFault.expired]; the token limit (507) and anything
/// else an unknown answer.
Future<BoschTokenStep> requestBoschToken(String host,
    {required String login,
    required String pass,
    int? port,
    Duration timeout = kReadTimeout}) async {
  final a = await lanTlsRequest(host, port ?? kBoschTokenPort, '/auth/token',
      form: {
        'grant_type': 'password',
        'username': login.trim(),
        'password': boschLabelPass(pass),
        'client_name': kBoschClientName,
      },
      timeout: timeout);
  if (a.status == 412) return const BoschPressButtons();
  if (a.status == 401 || a.status == 403) {
    throw const DeviceException(DeviceFault.expired, 'label');
  }
  final token = a.json is Map ? (a.json as Map)['access_token'] : null;
  if (a.status == 200 && token is String && token.isNotEmpty) {
    return BoschToken(token);
  }
  throw DeviceException(DeviceFault.unknownAnswer, 'status ${a.status}');
}

/// The label's Pass as the token request wants it: without hyphens or
/// spaces.
String boschLabelPass(String pass) => pass.replaceAll(RegExp(r'[-\s]'), '');

class BoschK40Reader implements DeviceReader {
  final String host;
  final int? port;

  /// The token from the gateway (never the label password).
  final String token;

  /// The certificate's pin from an earlier read; null at the first.
  final String? pin;

  /// Called with the certificate's pin after the first good read.
  final Future<void> Function(String pin)? onPin;
  final DateTime Function() now;
  BoschK40Reader(
    this.host, {
    required this.token,
    this.port,
    this.pin,
    this.onPin,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'Bosch';

  /// The resources read, each with its own GET ("Request each resource
  /// separately").
  static const paths = [
    '/heatSources/compressor/powerElecActual',
    '/heatSources/eHeater/powerElecActual',
    '/heatSources/dhw/cylinderTemperature',
  ];

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final p = port ?? kBoschDataPort;
    final auth = {'Authorization': 'Bearer $token'};
    var seen = pin;
    final got = <String, Object?>{};
    // Verbeteringen B22: one time budget for the three requests (the
    // reader contract: 5 s in all).
    final watch = Stopwatch()..start();
    for (final path in paths) {
      final left = timeout - watch.elapsed;
      if (left <= Duration.zero) {
        throw const DeviceException(DeviceFault.unreachable, 'timeout');
      }
      final a = await lanTlsRequest(host, p, path,
          headers: auth, pin: seen, timeout: left);
      seen = a.pin;
      if (a.status == 401 || a.status == 403) {
        throw const DeviceException(DeviceFault.expired);
      }
      if (a.status == 404) continue;
      if (a.status != 200) {
        throw DeviceException(DeviceFault.unknownAnswer, 'status ${a.status}');
      }
      got[path] = a.json;
    }
    final r = parse(got, now().toUtc());
    if (pin == null && seen != null) {
      // A store that cannot be written: pinned at the next read.
      try {
        await onPin?.call(seen);
      } catch (_) {}
    }
    return r;
  }

  /// The value of one floatValue resource in [unit]; null when it is not
  /// one, in another unit, or a sensor fault.
  static double? value(Object? json, String unit) {
    if (json is! Map) return null;
    final v = numOrNull(json['value']);
    if (v == null || !v.isFinite || _boschSensorFault.contains(v)) return null;
    if (json['unitOfMeasure'] != unit) return null;
    return v;
  }

  /// [got]: the answers by path (a resource that is not there is missing).
  static LiveReading parse(Map<String, Object?> got, DateTime atUtc) {
    final comp = value(got[paths[0]], 'W');
    final heater = value(got[paths[1]], 'W');
    final dhw = value(got[paths[2]], 'C');
    if (comp == null && heater == null && dhw == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    final w = comp == null && heater == null
        ? null
        : (comp ?? 0) + (heater ?? 0);
    return LiveReading(
      at: atUtc,
      source: 'Bosch',
      heatPumpW: w,
      dhwTempC: dhw,
    );
  }
}
