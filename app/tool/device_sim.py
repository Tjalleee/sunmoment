#!/usr/bin/env python3
"""KOPPEL-4: fake home devices on a laptop, to test device linking in the app
end to end in the home Wi-Fi (internal notes). Python stdlib only;
run with `python3 -I tool/device_sim.py`.

Serves the SAME fixtures as the tests (app/test/fixtures/devices/):
  HTTP   GET /api/v1/data                               HomeWizard P1 API v1
  HTTP   GET /api                                       HomeWizard P1 basic
                                                        information (serial)
  HTTP   GET /solar_api/v1/GetPowerFlowRealtimeData.fcgi Fronius Solar API V1
  HTTP   GET /rpc/EM.GetStatus, /rpc/EM1.GetStatus, /shelly  Shelly Pro 3EM/EM
  HTTP   GET /api/livedata/status                       OpenDTU (Hoymiles)
  HTTP   GET /getOutputData (own port, 8050)            APsystems EZ1
  UDP    ES.GetStatus (own port, 30000)                 Marstek Venus
  UDP    Marstek.GetDevice (same port; also to a broadcast address)
  Modbus TCP, function 0x03 (holding registers):
         unit 100                                       Victron GX (system)
         any other unit                                 SunSpec image (models
                                                        1, 103, 124, 802 or
                                                        the SMA fixture); other
                                                        addresses: Huawei map
  Modbus TCP, function 0x04 (input registers):
         unit 1                                         Sungrow map
Every other request: HTTP 404, Modbus exception 0x01/0x02, no UDP answer.
Nothing is written, nothing is sent anywhere; it only answers.

Logic cycle 2, round 7: --attack (repeatable) makes the devices misbehave
the way real ones do, to test the app's readers against it:
  modbus-rst        close the Modbus connection after a request, no answer
                    (a reboot, a wifi switch, a second client refused)
  modbus-stale-tid  send an old answer (other transaction id) first, then
                    the real one one byte at a time (TCP split up)
  huawei-silent-unit1  no answer at all for unit 1 on the Huawei map (an
                    SDongle that only answers unit 0)
  marstek-noise     a foreign packet (other id) and garbage before the
                    real UDP answer
  hw-socket         /api/v1/data answers like a HomeWizard Energy Socket
                    (its own active_power_w, not the home's connection)
  dtu-night         OpenDTU keeps its last total while no inverter is
                    reachable
  huawei-storage-busy  exception 0x06 (busy) for the storage registers
                    47000, 47089, 37758 and 37762 (LAUNCH-FLAGS: firmware
                    that does not serve them)

BACKLOG-DEVICES (K3, L21):
  --huawei-battery none  a SUN2000 without LUNA2000: product model 0,
                    charge register 0 (as some inverters answer)

The app uses the brands' own ports: HTTP 80 and Modbus 502 (both below 1024,
so they need root or, on Linux,
`sudo sysctl net.ipv4.ip_unprivileged_port_start=80`). For SunSpec only,
--modbus-port 1502 also works: the app tries 1502 for SolarEdge, KOSTAL and
"Andere SunSpec". With port 0 the system picks a free port; the chosen ports
are printed as `HTTP <port>`, `MODBUS <port>`, `APSYSTEMS <port>` and
`MARSTEK <port>` (the tests read them).
"""

import argparse
import json
import os
import socket
import socketserver
import struct
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

FIXTURES = os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir,
                        'test', 'fixtures', 'devices')

SUNSPEC = {
    'hybrid': 'sunspec_hybrid_storage.json',  # models 1, 103, 124, 802
    'sma': 'sunspec_sma_inverter.json',
}
FRONIUS = {
    'hybrid': 'fronius_powerflow_hybrid.json',
    'gen24': 'fronius_powerflow_gen24_primo.json',
    'plain': 'fronius_powerflow_non_hybrid.json',
}
HOMEWIZARD = 'homewizard_v1_data_p1_1fase.json'
VICTRON = 'victron_system_registers.json'
HUAWEI = 'huawei_registers.json'
SUNGROW = 'sungrow_input_registers.json'
SHELLY = {'em': 'shelly_em_getstatus.json', 'em1': 'shelly_em1_getstatus.json'}
SHELLY_INFO = 'shelly_info.json'
OPENDTU = 'opendtu_livedata_status.json'
APSYSTEMS = 'apsystems_getoutputdata.json'
MARSTEK = 'marstek_es_getstatus.json'
FRONIUS_PATH = '/solar_api/v1/GetPowerFlowRealtimeData.fcgi'
# BACKLOG-DEVICES (K3): GET /api of a P1 meter (fields of HomeWizard's v1
# "Basic information" page [P]; the serial is made up) and the answer to
# Marstek.GetDevice (fields of the draft Device Open API, as the community
# integration reads them [S]; MACs made up).
HW_BASIC = {'product_type': 'HWE-P1', 'product_name': 'P1 meter',
            'serial': '0000000000a1', 'firmware_version': '6.00',
            'api_version': 'v1'}
MARSTEK_DEVICE = {'device': 'VenusE', 'ver': 111,
                  'ble_mac': '0000000000b2', 'wifi_mac': '0000000000b3',
                  'wifi_name': 'example', 'ip': '0.0.0.0'}
ATTACKS = ('modbus-rst', 'modbus-stale-tid', 'huawei-silent-unit1',
           'marstek-noise', 'hw-socket', 'dtu-night', 'huawei-storage-busy')

# The keys of the Energy Socket table on HomeWizard's v1 measurement page [P];
# the values are made up.
HW_SOCKET = {
    'wifi_ssid': 'My Wi-Fi', 'wifi_strength': 92,
    'total_power_import_kwh': 30.511, 'total_power_import_t1_kwh': 30.511,
    'total_power_export_kwh': 0, 'total_power_export_t1_kwh': 0,
    'active_power_w': 1850.0, 'active_power_l1_w': 1850.0,
    'active_voltage_v': 230.1, 'active_current_a': 8.04,
    'active_reactive_power_var': 0, 'active_apparent_power_va': 1850,
    'active_power_factor': 1, 'active_frequency_hz': 50,
}


def dtu_night(status):
    """OpenDTU at night: the last total kept, no inverter reachable."""
    out = dict(status)
    out['inverters'] = [{'serial': '000000000000', 'name': 'Dak',
                         'order': 0, 'data_age': 30636,
                         'poll_enabled': True, 'reachable': False,
                         'producing': False}]
    return out


def load(name):
    with open(os.path.join(FIXTURES, name), encoding='utf-8') as f:
        return json.load(f)


def strip_meta(d):
    """The fixtures carry their source in `_bron`/`_source`; a device does not."""
    return {k: v for k, v in d.items() if k not in ('_bron', '_source')}


class Registers:
    """Holding registers: a SunSpec image (base + list) and Victron's map."""

    def __init__(self, sunspec, victron, huawei, sungrow):
        self.base = sunspec['base']
        self.image = sunspec['registers']
        self.victron_unit = victron['unit']
        self.victron = {int(k): v for k, v in victron['registers'].items()}
        self.huawei = {int(k): v for k, v in huawei['registers'].items()}
        self.sungrow_unit = sungrow['unit']
        self.sungrow = {int(k): v for k, v in sungrow['registers'].items()}

    @staticmethod
    def _from_map(regs, addr, count):
        out = []
        for a in range(addr, addr + count):
            if a not in regs:
                return 0x02
            out.append(regs[a])
        return out

    def read_input(self, unit, addr, count):
        """Input registers (0x04): only Sungrow's map."""
        if count < 1 or count > 125:
            return 0x03
        if unit != self.sungrow_unit:
            return 0x0B
        return self._from_map(self.sungrow, addr, count)

    def read(self, unit, addr, count):
        """The registers, or an exception code."""
        if count < 1 or count > 125:
            return 0x03
        if unit == self.victron_unit:
            out = []
            for a in range(addr, addr + count):
                if a not in self.victron:
                    return 0x02
                out.append(self.victron[a])
            return out
        start = addr - self.base
        if start < 0 or start + count > len(self.image):
            return self._from_map(self.huawei, addr, count)
        return self.image[start:start + count]


def modbus_handler(regs, log, attacks=()):
    class Handler(socketserver.BaseRequestHandler):
        def handle(self):
            sock = self.request
            sock.settimeout(10)
            while True:
                head = recv_exact(sock, 7)
                if head is None:
                    return
                tid, pid, length, unit = struct.unpack('>HHHB', head)
                body = recv_exact(sock, length - 1) if length > 1 else b''
                if body is None or pid != 0 or not body:
                    return
                if 'modbus-rst' in attacks:
                    log('modbus: attack rst')
                    return  # the connection closes without an answer
                fc = body[0]
                if ('huawei-silent-unit1' in attacks and unit == 1
                        and len(body) == 5
                        and struct.unpack('>H', body[1:3])[0] in regs.huawei):
                    log('modbus: attack silent unit 1')
                    continue  # never answers this unit
                if ('huawei-storage-busy' in attacks and len(body) == 5
                        and struct.unpack('>H', body[1:3])[0]
                        in (47000, 47089, 37758, 37762)):
                    log('modbus: attack storage busy')
                    pdu = bytes([fc | 0x80, 0x06])
                elif fc not in (0x03, 0x04) or len(body) != 5:
                    log(f'modbus unit {unit}: function {fc:#04x} refused')
                    pdu = bytes([fc | 0x80, 0x01])
                else:
                    addr, count = struct.unpack('>HH', body[1:5])
                    got = (regs.read(unit, addr, count) if fc == 0x03
                           else regs.read_input(unit, addr, count))
                    if isinstance(got, int):
                        log(f'modbus unit {unit} fc {fc} @{addr}+{count}: exception {got}')
                        pdu = bytes([fc | 0x80, got])
                    else:
                        log(f'modbus unit {unit} fc {fc} @{addr}+{count}')
                        pdu = bytes([fc, 2 * len(got)]) + struct.pack(
                            f'>{len(got)}H', *got)
                frame = struct.pack('>HHHB', tid, 0, len(pdu) + 1, unit) + pdu
                if 'modbus-stale-tid' in attacks:
                    old = struct.pack('>HHHB', (tid - 1) & 0xFFFF, 0,
                                      len(pdu) + 1, unit) + pdu
                    sock.sendall(old)
                    for b in frame:
                        sock.sendall(bytes([b]))
                else:
                    sock.sendall(frame)
    return Handler


def recv_exact(sock, n):
    b = b''
    while len(b) < n:
        try:
            chunk = sock.recv(n - len(b))
        except (socket.timeout, OSError):
            return None
        if not chunk:
            return None
        b += chunk
    return b


def http_handler(homewizard, fronius, fronius_off, log, shelly=None,
                 shelly_kind='em', shelly_info=None, opendtu=None,
                 apsystems=None):
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            path = self.path.split('?')[0]
            if path == '/api/v1/data' and homewizard is not None:
                self.answer(200, homewizard)
            elif path == '/api' and homewizard is not None:
                self.answer(200, HW_BASIC)
            elif path == FRONIUS_PATH and fronius is not None and not fronius_off:
                self.answer(200, fronius)
            elif path == '/rpc/EM.GetStatus' and shelly_kind == 'em' and shelly:
                self.answer(200, shelly)
            elif path == '/rpc/EM1.GetStatus' and shelly_kind == 'em1' and shelly:
                self.answer(200, shelly)
            elif path == '/shelly' and shelly_info is not None:
                self.answer(200, shelly_info)
            elif path == '/api/livedata/status' and opendtu is not None:
                self.answer(200, opendtu)
            elif path == '/getOutputData' and apsystems is not None:
                self.answer(200, apsystems)
            else:
                self.answer(404, {'error': 'not found'})

        def answer(self, status, body):
            data = json.dumps(body).encode()
            self.send_response(status)
            self.send_header('Content-Type', 'application/json')
            self.send_header('Content-Length', str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def log_message(self, fmt, *args):
            log('http ' + fmt % args)
    return Handler


def marstek_handler(status, log, attacks=()):
    """Answers ES.GetStatus only (never a Set method), with the request's id."""
    class Handler(socketserver.BaseRequestHandler):
        def handle(self):
            data, sock = self.request
            try:
                req = json.loads(data.decode('utf-8'))
            except (ValueError, UnicodeDecodeError):
                return
            if isinstance(req, dict) and req.get('method') == 'Marstek.GetDevice':
                log('marstek Marstek.GetDevice')
                body = {'id': req.get('id'), 'src': 'VenusE-example',
                        'result': MARSTEK_DEVICE}
                sock.sendto(json.dumps(body).encode(), self.client_address)
                return
            if not isinstance(req, dict) or req.get('method') != 'ES.GetStatus':
                log(f'marstek: {req!r} not answered')
                return
            log('marstek ES.GetStatus')
            if 'marstek-noise' in attacks:
                foreign = dict(status, id=(req.get('id') or 0) + 1)
                foreign['result'] = dict(status.get('result', {}), bat_soc=1)
                sock.sendto(json.dumps(foreign).encode(), self.client_address)
                sock.sendto(b'\x00garbage{', self.client_address)
            body = dict(status, id=req.get('id'))
            sock.sendto(json.dumps(body).encode(), self.client_address)
    return Handler


class TCPServer(socketserver.ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    p.add_argument('--bind', default='0.0.0.0',
                   help='address to listen on (default all; 127.0.0.1 for tests)')
    p.add_argument('--http-port', type=int, default=80)
    p.add_argument('--modbus-port', type=int, default=502)
    p.add_argument('--sunspec', choices=sorted(SUNSPEC), default='hybrid')
    p.add_argument('--fronius', choices=sorted(FRONIUS), default='hybrid')
    p.add_argument('--fronius-off', action='store_true',
                   help='answer 404 like a GEN24 with the Solar API switched off')
    p.add_argument('--apsystems-port', type=int, default=8050)
    p.add_argument('--marstek-port', type=int, default=30000)
    p.add_argument('--shelly', choices=sorted(SHELLY), default='em',
                   help='three-phase EM or one-phase EM1')
    p.add_argument('--attack', action='append', default=[],
                   choices=sorted(ATTACKS),
                   help='misbehave like a real device (see the top)')
    p.add_argument('--huawei-battery', choices=('luna', 'none'),
                   default='luna',
                   help='none: a SUN2000 without LUNA2000 (BACKLOG-DEVICES)')
    p.add_argument('--quiet', action='store_true')
    a = p.parse_args(argv)

    def log(msg):
        if not a.quiet:
            print(msg, file=sys.stderr, flush=True)

    huawei = load(HUAWEI)
    if a.huawei_battery == 'none':
        huawei = dict(huawei, registers=dict(
            huawei['registers'], **{'47000': 0, '47089': 0, '37760': 0,
                                    '37765': 0, '37766': 0, '37758': 0,
                                    '37759': 0, '37762': 0}))
    regs = Registers(load(SUNSPEC[a.sunspec]), load(VICTRON), huawei,
                     load(SUNGROW))
    hw = HW_SOCKET if 'hw-socket' in a.attack else strip_meta(load(HOMEWIZARD))
    dtu = strip_meta(load(OPENDTU))
    if 'dtu-night' in a.attack:
        dtu = dtu_night(dtu)
    http = ThreadingHTTPServer((a.bind, a.http_port), http_handler(
        hw, strip_meta(load(FRONIUS[a.fronius])),
        a.fronius_off, log, shelly=strip_meta(load(SHELLY[a.shelly])),
        shelly_kind=a.shelly, shelly_info=strip_meta(load(SHELLY_INFO)),
        opendtu=dtu))
    http.daemon_threads = True
    aps = ThreadingHTTPServer((a.bind, a.apsystems_port), http_handler(
        None, None, False, log, apsystems=strip_meta(load(APSYSTEMS))))
    aps.daemon_threads = True
    modbus = TCPServer((a.bind, a.modbus_port),
                       modbus_handler(regs, log, tuple(a.attack)))
    marstek = socketserver.ThreadingUDPServer(
        (a.bind, a.marstek_port),
        marstek_handler(strip_meta(load(MARSTEK)), log, tuple(a.attack)))
    marstek.daemon_threads = True
    print(f'HTTP {http.server_address[1]}', flush=True)
    print(f'MODBUS {modbus.server_address[1]}', flush=True)
    print(f'APSYSTEMS {aps.server_address[1]}', flush=True)
    print(f'MARSTEK {marstek.server_address[1]}', flush=True)
    for srv in (modbus, aps, marstek):
        threading.Thread(target=srv.serve_forever, daemon=True).start()
    try:
        http.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == '__main__':
    main()
