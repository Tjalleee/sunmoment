// KOPPEL-4 (internal notes): the short test report a tester can
// send after "Test" on the link screen. Only what helps fix a reader:
// brand, protocol, port and unit, which fields were read (values rounded),
// model and firmware as the device names them, and the error with its
// code. Never an address, serial, token, place or Wi-Fi name; [redact]
// runs over the whole text as a second guard. Pure: no I/O, no Flutter.
library;

import '../core/live_reading.dart';
import 'device_reader.dart';
import 'modbus/modbus_tcp_client.dart';

/// The info keys a report may show (anything else a device says, such as
/// `wifi_ssid` or `sn`, is left out).
const kReportInfoKeys = {
  'manufacturer',
  'model',
  'firmware',
  'models',
  'meter_model',
  'smr_version',
  'powerflow_version',
  // Verbeteringen B26: a Tasmota plug's own power, not used for Today.
  'plug_w',
  // Verbeteringen B29: SENEC's numbers as sent (the unit is not stated).
  'raw_grid',
  'raw_pv',
  'raw_battery',
  // Verbeteringen B33: how many records Victron VRM sent.
  'records',
};

/// The report text. [reading] or [error] (or both null: not tested).
String deviceTestReport({
  required String brand,
  required String protocol,
  int? port,
  int? unit,
  bool flipped = false,
  LiveReading? reading,
  Map<String, String> info = const {},
  DeviceException? error,
  String app = '',
  String platform = '',
  Duration? took,
  Duration? sampleAge,
}) {
  String w(double? v) => v == null ? '-' : '${(v / 10).round() * 10} W';
  final lines = <String>[
    'SunMoment device test',
    if (app.isNotEmpty) 'App: $app',
    if (platform.isNotEmpty) 'Phone: $platform',
    'Brand: $brand',
    'Protocol: $protocol',
    if (port != null) 'Port: $port',
    if (unit != null) 'Unit id: $unit',
    if (flipped) 'Sign: turned around by the user',
    for (final e in info.entries)
      if (kReportInfoKeys.contains(e.key)) '${_label(e.key)}: ${e.value}',
    // Group T (round 4): a slow device, and a device whose own clock puts
    // its reading back (Today shows only readings of the last 2 minutes).
    if (took != null) 'Answer time: ${took.inMilliseconds} ms',
    if (reading != null) ...[
      'Result: OK',
      if (sampleAge != null && sampleAge.inSeconds.abs() >= 30)
        'Reading time: ${sampleAge.inSeconds} s before the phone\'s clock',
      'Grid: ${w(reading.gridW)} (+ from grid, - to grid)',
      'Panels: ${w(reading.pvW)}',
      'Battery: ${w(reading.batteryW)} (+ discharging, - charging)',
      'Battery charge: ${reading.batterySocPct == null ? '-' : '${reading.batterySocPct!.round()} %'}',
      // KOPPEL-H2: a heat pump's power and hot water, when said.
      if (reading.heatPumpW != null) 'Heat pump: ${w(reading.heatPumpW)}',
      // Verbeteringen A33: a charger's power, and a battery's stored energy.
      if (reading.evChargeW != null) 'Car charging: ${w(reading.evChargeW)}',
      if (reading.batteryWh case final wh?)
        'Battery energy: ${(wh / 100).round() / 10} kWh',
      if (reading.dhwTempC case final c?) 'Hot water: ${c.toStringAsFixed(1)} °C',
    ],
    if (error != null) ...[
      'Result: ERROR ${error.fault.name}',
      if (error is ModbusException) 'Modbus exception: ${error.code}',
      if (_safeDetail(error.detail) case final d?) 'Detail: $d',
    ],
    'Compare: what does the brand\'s own app show at the same moment?',
  ];
  return redact(lines.join('\n'));
}

String _label(String k) => switch (k) {
      'manufacturer' => 'Manufacturer',
      'model' => 'Model',
      'firmware' => 'Firmware',
      'models' => 'SunSpec models',
      'meter_model' => 'Meter model',
      'smr_version' => 'DSMR version',
      'powerflow_version' => 'Solar API version',
      'plug_w' => 'Plug (not used for Today)',
      'raw_grid' => 'Raw grid value',
      'raw_pv' => 'Raw panels value',
      'raw_battery' => 'Raw battery value',
      'records' => 'Records',
      _ => k,
    };

/// An error detail only when it is one of the readers' own short words
/// ("timeout", "no SunS", "status 404", "meter: scatteredLight", "no
/// FSE250", "blocked 30 s", "error 40256"); OS messages may hold an
/// address. Verbeteringen B17: letters first, then letters, digits, space
/// and `:._-`, at most 32 characters and no run of more than 5 digits
/// ([redact] still runs over the whole text).
String? _safeDetail(String? d) {
  if (d == null) return null;
  if (!RegExp(r'^[A-Za-z][A-Za-z0-9 :._-]{0,31}$').hasMatch(d)) return null;
  if (RegExp(r'\d{6,}').hasMatch(d)) return null;
  return d;
}

/// Removes what could point to a person or a device: IPv4 and IPv6
/// addresses, `.local` names, e-mail addresses, and long runs of digits or
/// hex (serials, tokens, MAC addresses).
String redact(String text) => text
    .replaceAll(RegExp(r'\b\d{1,3}(\.\d{1,3}){3}\b'), '[ip]')
    // A MAC address written with colons.
    .replaceAll(RegExp(r'\b[0-9a-fA-F]{2}(:[0-9a-fA-F]{2}){5}\b'), '[id]')
    // IPv6: all eight groups, or shortened with "::". Not a clock time
    // such as 10:00:00, which a looser pattern took for an address.
    .replaceAll(
        RegExp(r'(?<![\w:])(?:[0-9a-fA-F]{1,4}(?::[0-9a-fA-F]{1,4}){7}|'
            r'(?:[0-9a-fA-F]{1,4}(?::[0-9a-fA-F]{1,4})*)?::'
            r'(?:[0-9a-fA-F]{1,4}(?::[0-9a-fA-F]{1,4})*)?)(?![\w:])'),
        '[ip]')
    // A MAC address written with dashes (Windows style).
    .replaceAll(RegExp(r'\b[0-9a-fA-F]{2}(-[0-9a-fA-F]{2}){5}\b'), '[id]')
    .replaceAll(RegExp(r'[\w.-]+\.local\b', caseSensitive: false), '[host]')
    .replaceAll(RegExp(r'\S+@\S+'), '[email]')
    .replaceAll(RegExp(r'\b(?=[0-9A-Za-z]*\d)[0-9A-Za-z]{10,}\b'), '[id]')
    .replaceAll(RegExp(r'\b\d{6,}\b'), '[id]');
