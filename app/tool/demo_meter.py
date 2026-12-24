#!/usr/bin/env python3
"""Demo video (.github/workflows/demovideo.yml): a pretend IAMMETER WEM3080
grid meter for the recording of "link a meter" on the iOS simulator. It is
NOT a device: it answers GET /api/monitorjson with the fixture
test/fixtures/devices/iammeter_demo_monitorjson.json (the shape of the
maker's own simulator answer, power -2100 W: 2.1 kW fed back) and every
other request with 404. Python stdlib only; nothing is written or sent.

  python3 -I -B tool/demo_meter.py --pick-address "$(ifconfig)"
      prints the first home-network IPv4 address in that ifconfig output
      (the rules of isPrivateHost in lib/devices/device_reader.dart:
      10/8, 172.16/12, 192.168/16, 169.254/16; never loopback), en0 first;
      exit 1 when there is none.
  sudo python3 -I -B tool/demo_meter.py --bind 10.1.0.5 --port 80
      serves until stopped; one line per request (method and path) on
      stdout, so the log shows that the app asked.
"""
import argparse
import ipaddress
import json
import os
import re
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
FIXTURE = os.path.join(HERE, '..', 'test', 'fixtures', 'devices',
                       'iammeter_demo_monitorjson.json')
PATH = '/api/monitorjson'


def load_payload(path=FIXTURE):
    """The fixture without its `_source` note (a meter does not send it)."""
    with open(path, encoding='utf-8') as f:
        data = json.load(f)
    return {k: v for k, v in data.items() if not k.startswith('_')}


def is_home_ipv4(text):
    """As isPrivateHost (device_reader.dart) for an IPv4 address."""
    try:
        ip = ipaddress.IPv4Address(text)
    except ValueError:
        return False
    a, b = ip.packed[0], ip.packed[1]
    return (a == 10 or (a == 172 and 16 <= b <= 31) or (a == 192 and b == 168)
            or (a == 169 and b == 254))


def pick_address(ifconfig_text):
    """The first home-network IPv4 in `ifconfig` output, en0 first, else
    the first other interface's; None when there is none."""
    found = []
    iface = None
    for line in ifconfig_text.splitlines():
        head = re.match(r'^([A-Za-z0-9_.-]+):\s', line)
        if head:
            iface = head.group(1)
            continue
        m = re.match(r'^\s+inet\s+(\d+\.\d+\.\d+\.\d+)\b', line)
        if m and iface is not None and is_home_ipv4(m.group(1)):
            found.append((iface, m.group(1)))
    for name, addr in found:
        if name == 'en0':
            return addr
    return found[0][1] if found else None


def handler_for(payload):
    body = json.dumps(payload, separators=(',', ':')).encode('utf-8')

    class Handler(BaseHTTPRequestHandler):
        server_version = 'demo-meter'
        sys_version = ''

        def do_GET(self):  # noqa: N802 (http.server's name)
            path = self.path.split('?', 1)[0]
            print(f'GET {path}', flush=True)
            if path == PATH:
                self.send_response(200)
                self.send_header('Content-Type', 'application/json')
                self.send_header('Content-Length', str(len(body)))
                self.end_headers()
                self.wfile.write(body)
            else:
                self.send_response(404)
                self.send_header('Content-Length', '0')
                self.end_headers()

        def log_message(self, *args):
            pass

    return Handler


def make_server(bind, port, payload=None):
    return ThreadingHTTPServer(
        (bind, port), handler_for(payload or load_payload()))


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    p.add_argument('--pick-address', metavar='IFCONFIG_OUTPUT')
    p.add_argument('--bind')
    p.add_argument('--port', type=int, default=80)
    a = p.parse_args(argv)
    if a.pick_address is not None:
        addr = pick_address(a.pick_address)
        if addr is None:
            return 1
        print(addr)
        return 0
    if not a.bind or not is_home_ipv4(a.bind):
        print('--bind: a home-network IPv4 address (the app refuses others)',
              file=sys.stderr)
        return 2
    server = make_server(a.bind, a.port)
    print(f'demo meter on http://{a.bind}:{a.port}{PATH}', flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == '__main__':
    sys.exit(main())
