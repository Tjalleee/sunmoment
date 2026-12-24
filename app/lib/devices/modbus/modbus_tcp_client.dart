// KOPPEL-2 (internal notes §0, §4, §6): a Modbus TCP
// client in pure Dart that can only READ. It sends two kinds of request:
// function 0x03, Read Holding Registers, and (RES-KOPPEL-2, Sungrow)
// function 0x04, Read Input Registers (Modbus Application Protocol
// v1.1b3 §6.3 and §6.4; MBAP header §4.1: transaction id, protocol id 0,
// length, unit id). There is no API that takes a function code, and no
// code path that writes: a test fails if this file ever sends anything
// else. At most 125 registers per request (the spec's limit for both), one
// request at a time, only to a home-network address, with timeouts.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../device_reader.dart';

/// The only function code this client sends (Read Holding Registers).
const kModbusReadHoldingRegisters = 0x03;

/// RES-KOPPEL-2: the other function code this client sends (Read Input
/// Registers, Modbus spec §6.4), for Sungrow. Also only reading.
const kModbusReadInputRegisters = 0x04;

/// The two read functions; the only values the function byte can take.
enum _ReadFn {
  holding(kModbusReadHoldingRegisters),
  input(kModbusReadInputRegisters);

  final int code;
  const _ReadFn(this.code);
}

/// RES-KOPPEL-2: how a device puts a 32-bit value in two registers.
/// Huawei: high word first (big-endian); Sungrow: low word first
/// ("swap: word" in mkaiser's modbus_sungrow.yaml).
enum WordOrder { highFirst, lowFirst }

/// The unsigned 32-bit value at [i] and [i] + 1 of [r].
int u32(List<int> r, int i, WordOrder o) => o == WordOrder.highFirst
    ? (r[i] << 16) | r[i + 1]
    : (r[i + 1] << 16) | r[i];

/// The signed 32-bit value at [i] and [i] + 1 of [r].
int s32(List<int> r, int i, WordOrder o) {
  final v = u32(r, i, o);
  return v >= 0x80000000 ? v - 0x100000000 : v;
}

/// The most registers one 0x03 request may ask for (Modbus spec §6.3).
const kModbusMaxRegisters = 125;

/// The device answered with a Modbus exception (function | 0x80).
class ModbusException extends DeviceException {
  /// The exception code (0x02: no such register, 0x0B: no answer from
  /// that unit, …).
  final int code;
  // Verbeteringen B6: 0x0A "Gateway Path Unavailable" and 0x0B "Gateway
  // Target Device Failed to Respond" (Modbus Application Protocol v1.1b3
  // §7): a gateway answered, the device behind it did not (asleep at
  // night, or another unit id). That is "not reachable", not an answer
  // this app does not know.
  ModbusException(this.code)
      : super(
            code == 0x0A || code == 0x0B
                ? DeviceFault.unreachable
                : DeviceFault.unknownAnswer,
            'modbus exception $code');
}

class ModbusTcpClient {
  final Socket _socket;
  final _buf = BytesBuilder(copy: false);
  final _waiting = <Completer<void>>[];
  StreamSubscription<Uint8List>? _sub;
  bool _closed = false;
  int _tid = 0;
  Future<void>? _busy;

  ModbusTcpClient._(this._socket) {
    _sub = _socket.listen((data) {
      _buf.add(data);
      // Never more than one answer's worth (MBAP max is 260 bytes).
      if (_buf.length > 4096) _fail();
      _wake();
    }, onError: (_) => _fail(), onDone: _fail, cancelOnError: true);
  }

  /// Connects to [host]:[port]; only a home-network address (§6).
  static Future<ModbusTcpClient> connect(String host, int port,
      {Duration timeout = kConnectTimeout}) async {
    if (!isPrivateHost(host)) {
      throw const DeviceException(DeviceFault.notPrivate);
    }
    // R13B (review 13 #10): a `.local` name only to a home-network address.
    final h = await lanAddress(host);
    try {
      final s = await Socket.connect(h, port, timeout: timeout);
      s.setOption(SocketOption.tcpNoDelay, true);
      return ModbusTcpClient._(s);
    } on SocketException catch (e) {
      throw socketFault(e); // KOPPEL-3: refused = interface off
    } on TimeoutException {
      throw const DeviceException(DeviceFault.unreachable, 'timeout');
    }
  }

  void _wake() {
    for (final c in _waiting) {
      if (!c.isCompleted) c.complete();
    }
    _waiting.clear();
  }

  void _fail() {
    _closed = true;
    _wake();
  }

  Future<void> _more() {
    if (_closed) {
      throw const DeviceException(DeviceFault.unreachable, 'closed');
    }
    final c = Completer<void>();
    _waiting.add(c);
    return c.future;
  }

  /// Reads [count] (1–125) holding registers from [address] (the protocol
  /// address, from 0) of [unit]. One request at a time.
  Future<List<int>> readHoldingRegisters(int unit, int address, int count,
          {Duration timeout = const Duration(seconds: 3)}) =>
      _request(_ReadFn.holding, unit, address, count, timeout);

  /// RES-KOPPEL-2: reads [count] (1–125) input registers (function 0x04)
  /// from [address] of [unit]. One request at a time.
  Future<List<int>> readInputRegisters(int unit, int address, int count,
          {Duration timeout = const Duration(seconds: 3)}) =>
      _request(_ReadFn.input, unit, address, count, timeout);

  Future<List<int>> _request(
      _ReadFn fn, int unit, int address, int count, Duration timeout) {
    if (count < 1 || count > kModbusMaxRegisters) {
      throw ArgumentError.value(count, 'count');
    }
    if (address < 0 || address + count > 0x10000) {
      throw ArgumentError.value(address, 'address');
    }
    if (unit < 0 || unit > 255) throw ArgumentError.value(unit, 'unit');
    final prev = _busy;
    final run = () async {
      if (prev != null) {
        try {
          await prev;
        } catch (_) {}
      }
      return _read(fn, unit, address, count).timeout(timeout, onTimeout: () {
        // The answer may still come later: this connection is no longer
        // in step, so it is closed.
        close();
        throw const DeviceException(DeviceFault.unreachable, 'timeout');
      });
    }();
    _busy = run;
    return run;
  }

  Future<List<int>> _read(_ReadFn fn, int unit, int address, int count) async {
    if (_closed) {
      throw const DeviceException(DeviceFault.unreachable, 'closed');
    }
    _tid = (_tid + 1) & 0xFFFF;
    final tid = _tid;
    final pdu = Uint8List(12);
    final bd = ByteData.sublistView(pdu)
      ..setUint16(0, tid)
      ..setUint16(2, 0) // protocol id: Modbus
      ..setUint16(4, 6) // unit id + 5 bytes of PDU
      ..setUint8(6, unit)
      ..setUint8(7, fn.code)
      ..setUint16(8, address)
      ..setUint16(10, count);
    assert(bd.getUint8(7) == kModbusReadHoldingRegisters ||
        bd.getUint8(7) == kModbusReadInputRegisters);
    // Logic cycle 2, round 7: a device that reset the connection (RST,
    // reboot, wifi switch) makes add/flush throw a SocketException or a
    // StateError; that is "not reachable", never an error of another kind
    // (the test screen only knew DeviceException and kept spinning).
    try {
      _socket.add(pdu);
      await _socket.flush();
    } on Object catch (_) {
      close();
      throw const DeviceException(DeviceFault.unreachable, 'send');
    }

    while (true) {
      final bytes = _buf.toBytes();
      if (bytes.length >= 7) {
        final h = ByteData.sublistView(bytes);
        final len = h.getUint16(4);
        if (len < 2 || len > 254) {
          close();
          throw const DeviceException(DeviceFault.unknownAnswer, 'mbap length');
        }
        if (bytes.length >= 6 + len) {
          final frame = Uint8List.sublistView(bytes, 0, 6 + len);
          final rest = Uint8List.fromList(bytes.sublist(6 + len));
          _buf.clear();
          if (rest.isNotEmpty) _buf.add(rest);
          if (h.getUint16(0) != tid) continue; // a late answer: skip it
          if (h.getUint16(2) != 0 || frame[6] != unit) {
            throw const DeviceException(DeviceFault.unknownAnswer, 'mbap');
          }
          final fc = frame[7];
          if (fc == (fn.code | 0x80)) {
            throw ModbusException(frame.length > 8 ? frame[8] : 0);
          }
          if (fc != fn.code ||
              frame.length < 9 ||
              frame[8] != count * 2 ||
              frame.length != 9 + count * 2) {
            throw const DeviceException(DeviceFault.unknownAnswer, 'pdu');
          }
          final d = ByteData.sublistView(frame, 9);
          return [for (var i = 0; i < count; i++) d.getUint16(i * 2)];
        }
      }
      await _more();
    }
  }

  /// Reads [count] registers in requests of at most 125.
  Future<List<int>> readMany(int unit, int address, int count,
      {Duration timeout = const Duration(seconds: 3)}) async {
    final out = <int>[];
    while (out.length < count) {
      final n = count - out.length > kModbusMaxRegisters
          ? kModbusMaxRegisters
          : count - out.length;
      out.addAll(await readHoldingRegisters(unit, address + out.length, n,
          timeout: timeout));
    }
    return out;
  }

  void close() {
    _closed = true;
    _wake();
    _sub?.cancel();
    _socket.destroy();
  }
}
