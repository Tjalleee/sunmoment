// Verbeteringen A1/A2: the Android wifi search (multicast_dns). A lookup's
// stream only closes when its own timeout fires (multicast_dns
// lookup_resolver.dart), so the PTR lookup must not use up the whole
// search time; one stale record skips only itself.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:multicast_dns/multicast_dns.dart';
import 'package:sunmoment/devices/discovery.dart';

/// Answers like multicast_dns: each lookup's records come quickly, but its
/// stream closes only when the lookup's timeout is up.
class _SlowCloseMdns implements MDnsClient {
  _SlowCloseMdns(this.answers);

  /// Per query name, the records it answers (none: silent until timeout).
  final Map<String, List<ResourceRecord>> answers;
  final asked = <String>[];

  @override
  Future<void> start(
      {InternetAddress? listenAddress,
      NetworkInterfacesFactory? interfacesFactory,
      int mDnsPort = 5353,
      InternetAddress? mDnsAddress,
      Function? onError}) async {}

  @override
  void stop() {}

  @override
  Stream<T> lookup<T extends ResourceRecord>(ResourceRecordQuery query,
      {Duration timeout = const Duration(seconds: 5)}) {
    asked.add(query.fullyQualifiedName);
    final c = StreamController<T>();
    Timer(const Duration(milliseconds: 5), () {
      for (final r in answers[query.fullyQualifiedName] ?? const []) {
        if (r is T && r.resourceRecordType == query.resourceRecordType) {
          c.add(r);
        }
      }
    });
    Timer(timeout, c.close);
    return c.stream;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _type = '_test._tcp';
const _far = 1 << 40;

ResourceRecord _ptr(String name) =>
    PtrResourceRecord('$_type.local', _far, domainName: name);
ResourceRecord _srv(String name, String target) => SrvResourceRecord(name, _far,
    target: target, port: 80, priority: 0, weight: 0);
ResourceRecord _txt(String name) =>
    TxtResourceRecord(name, _far, text: 'p=/ws\nserial=abc');
ResourceRecord _a(String target, String ip) =>
    IPAddressResourceRecord(target, _far, address: InternetAddress(ip));

void main() {
  test('A1: PTR, SRV, TXT and A within the search time (the PTR stream '
      'closes only at its timeout)', () async {
    const name = 'dongle._test._tcp.local';
    final mdns = _SlowCloseMdns({
      '$_type.local': [_ptr(name)],
      name: [_srv(name, 'dongle.local'), _txt(name)],
      'dongle.local': [_a('dongle.local', '192.168.1.40')],
    });
    const time = Duration(seconds: 2);
    final watch = Stopwatch()..start();
    final found = await browseService(_type,
        client: () => mdns, time: time, ios: false);
    watch.stop();
    expect(found, hasLength(1));
    expect(found.single.host, '192.168.1.40');
    expect(found.single.port, 80);
    expect(found.single.txt['p'], '/ws');
    // Each lookup ends at its first answer, not at its timeout.
    expect(watch.elapsed, lessThan(time + const Duration(milliseconds: 500)));
  });

  test('A1: the old way (PTR with the whole time) would have left nothing '
      'for the SRV lookup; the search now keeps at least kResolveMin', () {
    expect(kPtrShare, lessThan(1));
    expect(kResolveMin, greaterThan(Duration.zero));
  });

  test('A2: a stale record (no SRV answer) skips only itself', () async {
    const gone = 'gone._test._tcp.local';
    const here = 'here._test._tcp.local';
    final mdns = _SlowCloseMdns({
      '$_type.local': [_ptr(gone), _ptr(here)],
      here: [_srv(here, 'here.local'), _txt(here)],
      'here.local': [_a('here.local', '192.168.1.41')],
    });
    final found = await browseService(_type,
        client: () => mdns, time: const Duration(seconds: 2), ios: false);
    expect(found.map((f) => f.host), ['192.168.1.41']);
    expect(mdns.asked, contains(gone));
  });

  test('a public address is never kept', () async {
    const name = 'far._test._tcp.local';
    final mdns = _SlowCloseMdns({
      '$_type.local': [_ptr(name)],
      name: [_srv(name, 'far.local')],
      'far.local': [_a('far.local', '8.8.8.8')],
    });
    final found = await browseService(_type,
        client: () => mdns, time: const Duration(seconds: 1), ios: false);
    expect(found, isEmpty);
  });
}
