// Verbeteringen A8: the address as people know it. Home Assistant users
// type "http://192.168.1.20:8123" or "homeassistant.local:8123"; others
// copy "192.168.1.20/" from a browser. Only the host is checked against
// the home network (device_reader.dart isPrivateHost); a typed port
// becomes the link's port. Pure: no I/O.
library;

/// The host and port in what the user typed: a leading http:// or
/// https:// goes, anything from the first "/" on goes, and a trailing
/// ":<1-65535>" becomes the port (outside the brackets of an IPv6
/// address). A bare IPv6 address keeps all its colons.
(String host, int? port) normalizeLanInput(String typed) {
  var t = typed.trim();
  final scheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').firstMatch(t);
  if (scheme != null) t = t.substring(scheme.end);
  final slash = t.indexOf('/');
  if (slash >= 0) t = t.substring(0, slash);
  // "user@host" from a copied link: only the host.
  final at = t.lastIndexOf('@');
  if (at >= 0) t = t.substring(at + 1);
  if (t.startsWith('[')) {
    final close = t.indexOf(']');
    if (close < 0) return (t, null);
    final host = t.substring(0, close + 1);
    final rest = t.substring(close + 1);
    if (rest.isEmpty) return (host, null);
    final p = _port(rest);
    return p == null ? (t, null) : (host, p);
  }
  final colon = t.indexOf(':');
  // More than one colon: an IPv6 address without brackets, kept whole.
  if (colon < 0 || colon != t.lastIndexOf(':')) return (t, null);
  final p = _port(t.substring(colon));
  return p == null ? (t, null) : (t.substring(0, colon), p);
}

int? _port(String s) {
  final m = RegExp(r'^:(\d{1,5})$').firstMatch(s);
  if (m == null) return null;
  final n = int.parse(m.group(1)!);
  return n >= 1 && n <= 65535 ? n : null;
}
