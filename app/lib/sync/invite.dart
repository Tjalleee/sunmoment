// SAFE-PAIR (19 December 2026; all relevant data shared between housemates):
// linking a phone to the household with a code that lives 10 minutes, works
// once, and does not hold the household key.
//
// Before, the pairing code (SM1, [Household.pairingCode]) WAS the key:
// whoever got it (a message kept for years, a screenshot) was in, and
// nobody was asked. Now:
//
//  1. A linked phone (the host) makes an invite: a random number for a
//     place on the sync server (16 bytes, as a household number) and a
//     secret (16 bytes). The code shown, "SM2-…", holds only those two.
//     The host puts one block there: its new P-256 public key and the
//     time the code ends ([kInviteLife]), sealed with a key made from the
//     secret, so only someone with the code can read it.
//  2. The new phone (the guest) reads the code, makes its own P-256 key
//     pair and puts a block next to it: its public key and its name.
//  3. Both work out the same number from the code and the two public
//     keys ([inviteNumber], 10–99). The guest shows it big. The host shows
//     who asks and three numbers; the user taps the one on the other
//     phone (as in an authenticator app). A wrong tap, a "no", or two
//     phones asking at once (the code reached someone else too) ends the
//     invite.
//  4. Only after that tap the host sends the household number and key,
//     sealed with a key from the ECDH secret of the two key pairs and the
//     code's secret ([giftKey]). Whoever only has the code cannot open it
//     (no private key); the server cannot either (no code, no private key).
//  5. The guest takes the gift, joins as with a code before
//     ([joinHouseholdWith]) and removes its block; the host removes its own.
//
// Every block has its own random write token (the server keeps the hash of
// the first one, sync/edge.ts): someone with the code can add a block, but
// cannot change or remove the host's or the guest's. The server needs no
// change: an invite is a household with two slots for the server.
//
// The key pairs: P-256 by the system (CryptoKit, Android's KeyAgreement),
// see crypto.dart. Not kept anywhere: they live in memory for one invite.
//
// Left on purpose: someone who has BOTH the code (within its 10 minutes)
// AND control of the server could hide the real guest and try key pairs
// until the number matches (two digits). That needs the code first; a
// leaked code alone gives nothing any more: a second block that says
// "host" (someone with the code who wants the new phone in their own
// household) ends the invite on both phones.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/net_log.dart';
import '../data/os_http.dart';
import 'crypto.dart';
import 'household.dart';
import 'phone_name.dart';

/// How long a code works: from the moment the host makes it.
const kInviteLife = Duration(minutes: 10);

/// A guest's clock may differ from the host's this much.
const kInviteClockSlack = Duration(minutes: 2);

/// How often a waiting phone looks again.
const kInvitePoll = Duration(seconds: 3);

const _timeout = Duration(seconds: 15);

/// Group H (round 2): a write the server took. sync/edge.ts answers 204;
/// 200 counts too, as in the household sync (sync.dart), so a proxy or a
/// later server that answers 200 does not end every invite.
bool _written(int? status) => status == 204 || status == 200;

/// Group H (round 2): the server's brake on new slots (sync/edge.ts: at
/// most 10 an hour per network address; an invite takes two).
const _busy = 429;

/// Group H (round 2): until when (UTC) the server asked to wait after the
/// last 429 of an invite, from its Retry-After; null when it named no
/// time (the screen then says "in an hour").
DateTime? inviteBusyUntil;

void _noteBusy(_Server s) {
  final secs = int.tryParse(s.retryAfter?.trim() ?? '');
  inviteBusyUntil = secs == null || secs < 0
      ? null
      : clock.now().toUtc().add(Duration(seconds: secs.clamp(0, 3600)));
}

String _hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

Uint8List _unhex(String s) => Uint8List.fromList([
      for (var i = 0; i + 1 < s.length; i += 2)
        int.parse(s.substring(i, i + 2), radix: 16)
    ]);

/// The code of an invite: "SM2-" + 43 characters (base64url of the place
/// and the secret) + "-" + a 4-character check (as the SM1 code).
class InviteCode {
  static const prefix = 'SM2-';

  /// The invite's place on the server: 32 hex characters.
  final String id;

  /// 16 random bytes; never sent to the server.
  final Uint8List secret;

  InviteCode(this.id, this.secret);

  /// A new code from 32 bytes of [random] (crypto.dart).
  static Future<InviteCode> create() async {
    final b = await SyncCrypto.instance.randomBytes(32);
    return InviteCode(_hex(b.sublist(0, 16)), Uint8List.fromList(b.sublist(16)));
  }

  String get text {
    final raw = Uint8List.fromList([..._unhex(id), ...secret]);
    return '$prefix${base64Url.encode(raw).replaceAll('=', '')}-${_check(raw)}';
  }

  @override
  String toString() => 'InviteCode(…)';

  static final _re = RegExp(
      '${RegExp.escape(prefix)}[A-Za-z0-9_-]{43}-[A-Za-z0-9_-]{4}',
      caseSensitive: false);

  /// The invite code in [text] (a whole pasted message, broken over lines
  /// or not), or null.
  static String? codeIn(String text) =>
      _re.firstMatch(normalizeCodeDashes(text).replaceAll(RegExp(r'\s'), ''))?.group(0);

  /// The code in [text], or null when there is none or its check fails.
  static InviteCode? parse(String text) {
    final t = codeIn(text);
    if (t == null) return null;
    final body = t.substring(prefix.length, prefix.length + 43);
    final check = t.substring(prefix.length + 44);
    final Uint8List raw;
    try {
      raw = base64Url.decode(base64Url.normalize(body));
    } catch (_) {
      return null;
    }
    if (raw.length != 32 || check != _check(raw)) return null;
    return InviteCode(_hex(raw.sublist(0, 16)), Uint8List.fromList(raw.sublist(16)));
  }

  /// FNV-1a over [raw], 24 bits, base64url (as [Household.pairingCode]).
  static String _check(Uint8List raw) {
    var h = 0x811c9dc5;
    for (final b in raw) {
      h = ((h ^ b) * 0x01000193) & 0xffffffff;
    }
    return base64Url.encode([(h >> 16) & 0xff, (h >> 8) & 0xff, h & 0xff]);
  }
}

/// The key that seals the blocks of invite [c].
@visibleForTesting
Future<Uint8List> inviteKey(InviteCode c) => SyncCrypto.instance.hmacSha256(
    key: c.secret, data: utf8.encode('sunmoment-invite-key-v1|${c.id}'));

List<int> _aad(InviteCode c, String slot) =>
    utf8.encode('sunmoment-invite-v1|${c.id}|$slot');

@visibleForTesting
Future<String> sealInviteBlock(
        InviteCode c, String slot, Map<String, dynamic> j) async =>
    base64.encode(await SyncCrypto.instance.seal(
        key: await inviteKey(c),
        plaintext: utf8.encode(jsonEncode(j)),
        aad: _aad(c, slot)));

@visibleForTesting
Future<Map<String, dynamic>?> openInviteBlock(
    InviteCode c, String slot, String blob) async {
  try {
    final raw = base64.decode(blob);
    final clear = await SyncCrypto.instance
        .open(key: await inviteKey(c), sealed: raw, aad: _aad(c, slot));
    if (clear == null) return null;
    final j = jsonDecode(utf8.decode(clear));
    return j is Map<String, dynamic> && j['v'] == 1 ? j : null;
  } on FormatException {
    return null;
  }
}

/// The number both phones show for host key [hostPub] and guest key
/// [guestPub]: 10–99, from the code's secret and both keys.
Future<int> inviteNumber(
    InviteCode c, List<int> hostPub, List<int> guestPub) async {
  final h = await SyncCrypto.instance.hmacSha256(
      key: c.secret,
      data: utf8.encode(
          'sunmoment-invite-number-v1|${c.id}|${_hex(hostPub)}|${_hex(guestPub)}'));
  return 10 + ((h[0] << 8) | h[1]) % 90;
}

/// The key of the gift: from the ECDH [shared] secret, the code (its
/// secret too) and both public keys. Neither the code alone nor the server
/// can make it.
@visibleForTesting
Future<Uint8List> giftKey(InviteCode c, List<int> shared, List<int> hostPub,
        List<int> guestPub) =>
    SyncCrypto.instance.hmacSha256(
        key: shared,
        data: utf8.encode('sunmoment-invite-gift-v1|${c.id}|${_hex(c.secret)}|'
            '${_hex(hostPub)}|${_hex(guestPub)}'));

List<int> _giftAad(InviteCode c, String guestSlot) =>
    utf8.encode('sunmoment-invite-gift-v1|${c.id}|$guestSlot');

Uint8List? _pub(Object? b64) {
  if (b64 is! String) return null;
  try {
    final b = base64.decode(b64);
    return b.length == 65 && b[0] == 4 ? b : null;
  } on FormatException {
    return null;
  }
}

/// The server's few calls for an invite (the same endpoints as the sync).
/// Tests: the client the invite screens use (lib/ui/invite_card.dart).
@visibleForTesting
http.Client? debugInviteClient;

class _Server {
  final http.Client c;
  final String base;
  _Server(http.Client? client, String url)
      : c = netLogged(client ?? debugInviteClient ?? osHttpClient(), NetService.household,
            NetSent.household),
        base = url.replaceAll(RegExp(r'/+$'), '');

  Map<String, String> get _agent => {'User-Agent': appUserAgent};

  /// The blocks of invite [id] by slot; null when the server could not
  /// be asked.
  Future<Map<String, String>?> blocks(String id) async {
    try {
      final r = await sendWithTimeout(c, 'GET', Uri.parse('$base/v1/$id'),
          headers: _agent, timeout: _timeout);
      if (r.statusCode != 200) return null;
      final j = jsonDecode(r.body);
      final d = j is Map ? j['devices'] : null;
      if (d is! Map) return null;
      return {
        for (final e in d.entries)
          if (e.key is String && e.value is String)
            e.key as String: e.value as String
      };
    } catch (_) {
      return null;
    }
  }

  /// The Retry-After of the last [put] that got a 429.
  String? retryAfter;

  Future<int?> put(String id, String slot, String token, String body) async {
    try {
      final r = await sendWithTimeout(c, 'PUT', Uri.parse('$base/v1/$id/$slot'),
          headers: {
            ..._agent,
            'X-Write-Token': token,
            'Content-Type': 'text/plain',
          },
          body: body,
          timeout: _timeout);
      retryAfter = r.statusCode == _busy ? r.headers['retry-after'] : null;
      // Group AI (round 6): a Wi-Fi login page's 200 is no write (the
      // server answers 204 without a body): no connection, as for [blocks].
      if (isCaptivePortalAnswer(r)) return null;
      return r.statusCode;
    } catch (_) {
      return null;
    }
  }

  Future<bool> delete(String id, String slot, String token) async {
    try {
      final r = await sendWithTimeout(
          c, 'DELETE', Uri.parse('$base/v1/$id/$slot'),
          headers: {..._agent, 'X-Write-Token': token}, timeout: _timeout);
      // Group AI (round 6): nor is it a removal.
      if (isCaptivePortalAnswer(r)) return false;
      return _written(r.statusCode) || r.statusCode == 404;
    } catch (_) {
      return false;
    }
  }
}

Future<({String slot, String token})> _newSlot() async {
  final b = await SyncCrypto.instance.randomBytes(48);
  return (slot: _hex(b.sublist(0, 16)), token: _hex(b.sublist(16)));
}

/// A phone that asks to join ([InviteHost.check]).
class InviteRequest {
  final String slot;

  /// Its name ([PhoneNames]); '' when it has none.
  final String name;
  final Uint8List publicKey;

  /// The number on that phone.
  final int number;

  /// [number] and two others, in a random order: the host taps one.
  final List<int> choices;
  const InviteRequest(
      this.slot, this.name, this.publicKey, this.number, this.choices);
}

/// How an invite stands on the host.
enum HostState {
  /// Nobody asked yet.
  waiting,

  /// One phone asks ([InviteHostCheck.request]).
  request,

  /// More than one phone asked: the code reached someone else too. The
  /// invite is ended.
  tooMany,

  /// [kInviteLife] is over. The invite is ended.
  expired,

  /// The server could not be asked this time; try again.
  offline,
}

typedef InviteHostCheck = ({HostState state, InviteRequest? request});

/// How a gift stands on the host after the tap ([InviteHost.giftState]).
enum GiftState { waiting, taken, failed, offline }

/// The linked phone's side of an invite.
class InviteHost {
  final InviteCode code;
  final DateTime expiresUtc;
  final _Server _s;
  final EcdhKeyPair _keys;
  final String _slot, _token;
  final DateTime Function() _now;
  bool _closed = false;

  InviteHost._(this.code, this.expiresUtc, this._s, this._keys, this._slot,
      this._token, this._now);

  /// Makes an invite and puts its first block on the server at [url];
  /// null when that did not work (no network, or no server).
  static Future<InviteHost?> create(
          {required String url,
          http.Client? client,
          String name = '',
          DateTime Function()? now}) async =>
      (await tryCreate(url: url, client: client, name: name, now: now)).$1;

  /// [create], and whether it failed on the server's brake on new slots
  /// (HTTP 429): then the screen says to try again in an hour instead of
  /// "no connection" (group H, round 2).
  static Future<(InviteHost?, bool busy)> tryCreate(
      {required String url,
      http.Client? client,
      String name = '',
      DateTime Function()? now}) async {
    if (url.isEmpty) return (null, false);
    final clockNow = now ?? clock.now;
    final s = _Server(client, url);
    final code = await InviteCode.create();
    final keys = await SyncCrypto.instance.ecdhKeyPair();
    final slot = await _newSlot();
    final exp = clockNow().toUtc().add(kInviteLife);
    final block = await sealInviteBlock(code, slot.slot, {
      'v': 1,
      'role': 'host',
      'pub': base64.encode(keys.publicKey),
      'exp': exp.millisecondsSinceEpoch,
      if (name.isNotEmpty) 'name': name,
    });
    final st = await s.put(code.id, slot.slot, slot.token, block);
    if (st == _busy) _noteBusy(s);
    if (!_written(st)) return (null, st == _busy);
    return (
      InviteHost._(code, exp, s, keys, slot.slot, slot.token, clockNow),
      false
    );
  }

  bool get expired => !_now().toUtc().isBefore(expiresUtc);

  /// Looks whether a phone asks. Ends the invite by itself when it is
  /// over or when more than one phone asks.
  Future<InviteHostCheck> check() async {
    if (_closed || expired) {
      await close();
      return (state: HostState.expired, request: null);
    }
    final blocks = await _s.blocks(code.id);
    if (blocks == null) return (state: HostState.offline, request: null);
    final asks = <InviteRequest>[];
    var fakeHost = false;
    for (final e in blocks.entries) {
      if (e.key == _slot) continue;
      final j = await openInviteBlock(code, e.key, e.value);
      // Another block that says "host": someone else has the code and
      // tries to take the new phone into their own household.
      if (j != null && j['role'] == 'host') fakeHost = true;
      final pub = _pub(j?['pub']);
      if (j == null || j['role'] != 'guest' || pub == null) continue;
      final n = await inviteNumber(code, _keys.publicKey, pub);
      asks.add(InviteRequest(e.key, _name(j['name']), pub, n, _choices(n)));
    }
    if (asks.length > 1 || fakeHost) {
      await close();
      return (state: HostState.tooMany, request: null);
    }
    return asks.isEmpty
        ? (state: HostState.waiting, request: null)
        : (state: HostState.request, request: asks.single);
  }

  static final _rnd = Random.secure();

  static List<int> _choices(int right) {
    final out = <int>{right};
    while (out.length < 3) {
      out.add(10 + _rnd.nextInt(90));
    }
    return out.toList()..shuffle(_rnd);
  }

  /// The user tapped [number] for [r]: the right one sends the household
  /// [h] to that phone only; a wrong one ends the invite. Whether the
  /// household was sent.
  Future<bool> answer(InviteRequest r, int number, Household h) async {
    if (number != r.number || expired || _closed) {
      await close();
      return false;
    }
    final shared = await SyncCrypto.instance
        .ecdh(privateKey: _keys.privateKey, peerPublicKey: r.publicKey);
    if (shared == null) {
      await close();
      return false;
    }
    final k = await giftKey(code, shared, _keys.publicKey, r.publicKey);
    final gift = await SyncCrypto.instance.seal(
        key: k,
        plaintext: utf8.encode(jsonEncode(
            {'v': 1, 'id': h.id, 'key': base64.encode(h.key)})),
        aad: _giftAad(code, r.slot));
    final block = await sealInviteBlock(code, _slot, {
      'v': 1,
      'role': 'host',
      'pub': base64.encode(_keys.publicKey),
      'exp': expiresUtc.millisecondsSinceEpoch,
      'for': r.slot,
      'gift': base64.encode(gift),
    });
    return _written(await _s.put(code.id, _slot, _token, block));
  }

  /// No (the user said no, or left the screen): the invite ends.
  Future<void> refuse() => close();

  /// Whether the guest took the gift (its block is gone); null offline.
  Future<bool?> taken(InviteRequest r) async {
    final blocks = await _s.blocks(code.id);
    return blocks == null ? null : !blocks.containsKey(r.slot);
  }

  /// How the gift for [r] stands after [answer]: taken (the guest's block
  /// is gone), failed (the guest could not join and said so,
  /// [InviteGuest.fail]), still waiting, or offline.
  Future<GiftState> giftState(InviteRequest r) async {
    final blocks = await _s.blocks(code.id);
    if (blocks == null) return GiftState.offline;
    final blob = blocks[r.slot];
    if (blob == null) return GiftState.taken;
    final j = await openInviteBlock(code, r.slot, blob);
    return j != null && j['role'] == 'guest' && j['failed'] == true
        ? GiftState.failed
        : GiftState.waiting;
  }

  /// Removes this invite's block from the server. Safe to call twice.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _s.delete(code.id, _slot, _token);
  }
}

/// The name in another phone's block, as a phone name is kept here
/// ([PhoneNames.clean]). Group H (round 2): cut by what the eye counts as
/// characters, not by UTF-16 units: a name of 40 units ending in an emoji
/// or an accent was cut in half and showed a broken sign; and zero-width
/// spaces are taken out, as in the household sync.
String _name(Object? raw) => PhoneNames.clean(raw);

/// How an invite stands on the new phone.
enum GuestState {
  /// Waiting for the tap on the other phone.
  waiting,

  /// The household came: [InviteGuestCheck.household] is to be joined.
  joined,

  /// The other phone said no, or the code ended (its block is gone).
  ended,

  /// The server could not be asked this time; try again.
  offline,
}

typedef InviteGuestCheck = ({GuestState state, Household? household});

/// Why [InviteGuest.start] did not start. Group H (round 2): [busy], the
/// server's brake on new slots (HTTP 429): try again in an hour; before,
/// it said the code had ended.
enum GuestStartFault { badCode, ended, offline, busy }

/// The new phone's side of an invite.
class InviteGuest {
  final InviteCode code;

  /// The number to show; the host taps the same.
  final int number;

  /// The name of the phone that made the code; '' when it has none.
  final String hostName;
  final _Server _s;
  final EcdhKeyPair _keys;
  final Uint8List _hostPub;
  final String _hostSlot, _slot, _token;
  final DateTime _endUtc;
  final DateTime Function() _now;
  bool _closed = false;

  InviteGuest._(this.code, this.number, this.hostName, this._s, this._keys,
      this._hostPub, this._hostSlot, this._slot, this._token, this._endUtc,
      this._now);

  /// Reads the invite of [text] and asks to join; a [GuestStartFault]
  /// when it cannot.
  static Future<(InviteGuest?, GuestStartFault?)> start(String text,
      {required String url,
      http.Client? client,
      String name = '',
      DateTime Function()? now}) async {
    final code = InviteCode.parse(text);
    if (code == null || url.isEmpty) return (null, GuestStartFault.badCode);
    final clockNow = now ?? clock.now;
    final s = _Server(client, url);
    final blocks = await s.blocks(code.id);
    if (blocks == null) return (null, GuestStartFault.offline);
    String? hostSlot;
    Map<String, dynamic>? host;
    var hosts = 0;
    for (final e in blocks.entries) {
      final j = await openInviteBlock(code, e.key, e.value);
      if (j == null || j['role'] != 'host') continue;
      // Every block that says "host" counts, with a gift or not: a second
      // one was put there by someone else with the code, and the guest
      // cannot tell which is the real phone. Then nobody is trusted.
      hosts++;
      if (j['gift'] == null) {
        hostSlot = e.key;
        host = j;
      }
    }
    final hostPub = _pub(host?['pub']);
    final exp = host?['exp'];
    if (hosts != 1 || host == null || hostPub == null || exp is! int) {
      return (null, GuestStartFault.ended);
    }
    final end = DateTime.fromMillisecondsSinceEpoch(exp, isUtc: true)
        .add(kInviteClockSlack);
    if (!clockNow().toUtc().isBefore(end)) return (null, GuestStartFault.ended);
    final keys = await SyncCrypto.instance.ecdhKeyPair();
    final slot = await _newSlot();
    final block = await sealInviteBlock(code, slot.slot, {
      'v': 1,
      'role': 'guest',
      'pub': base64.encode(keys.publicKey),
      if (name.isNotEmpty) 'name': name,
    });
    final st = await s.put(code.id, slot.slot, slot.token, block);
    if (st == null || st >= 500) return (null, GuestStartFault.offline);
    if (st == _busy) {
      _noteBusy(s);
      return (null, GuestStartFault.busy);
    }
    if (!_written(st)) return (null, GuestStartFault.ended);
    final n = await inviteNumber(code, hostPub, keys.publicKey);
    return (
      InviteGuest._(code, n, _name(host['name']), s, keys, hostPub, hostSlot!,
          slot.slot, slot.token, end, clockNow),
      null
    );
  }

  /// Looks whether the other phone answered.
  Future<InviteGuestCheck> check() async {
    if (_closed || !_now().toUtc().isBefore(_endUtc)) {
      await close();
      return (state: GuestState.ended, household: null);
    }
    final blocks = await _s.blocks(code.id);
    if (blocks == null) return (state: GuestState.offline, household: null);
    final blob = blocks[_hostSlot];
    final host = blob == null ? null : await openInviteBlock(code, _hostSlot, blob);
    if (host == null || host['role'] != 'host') {
      await close();
      return (state: GuestState.ended, household: null);
    }
    final gift = host['gift'];
    if (host['for'] != _slot || gift is! String) {
      return (state: GuestState.waiting, household: null);
    }
    final h = await _open(gift);
    if (h == null) {
      await close();
      return (state: GuestState.ended, household: null);
    }
    return (state: GuestState.joined, household: h);
  }

  Future<Household?> _open(String gift) async {
    final shared = await SyncCrypto.instance
        .ecdh(privateKey: _keys.privateKey, peerPublicKey: _hostPub);
    if (shared == null) return null;
    final k = await giftKey(code, shared, _hostPub, _keys.publicKey);
    final Uint8List sealed;
    try {
      sealed = base64.decode(gift);
    } on FormatException {
      return null;
    }
    final clear = await SyncCrypto.instance
        .open(key: k, sealed: sealed, aad: _giftAad(code, _slot));
    if (clear == null) return null;
    try {
      final j = jsonDecode(utf8.decode(clear));
      if (j is! Map || j['v'] != 1) return null;
      final id = j['id'], key = j['key'];
      if (id is! String || !RegExp(r'^[0-9a-f]{32}$').hasMatch(id)) return null;
      if (key is! String) return null;
      final kb = base64.decode(key);
      if (kb.length != 32) return null;
      final dev = await SyncCrypto.instance.randomBytes(16);
      return Household(id: id, key: kb, deviceId: _hex(dev));
    } catch (_) {
      return null;
    }
  }

  /// The household came but could not be joined on this phone (its
  /// storage failed): the block says so, so the other phone does not say
  /// "linked" ([InviteHost.giftState]). The block stays until [close].
  Future<void> fail() async {
    if (_closed) return;
    final block = await sealInviteBlock(code, _slot, {
      'v': 1,
      'role': 'guest',
      'pub': base64.encode(_keys.publicKey),
      'failed': true,
    });
    await _s.put(code.id, _slot, _token, block);
  }

  /// Removes this phone's block from the server. Safe to call twice.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _s.delete(code.id, _slot, _token);
  }
}
