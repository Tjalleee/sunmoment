"""Tests for tool/demo_meter.py (the pretend meter of the demo video).

  cd app && python3 -I -B -m unittest discover -s tool -p 'demo_meter_test.py'
"""
import json
import os
import sys
import threading
import unittest
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import demo_meter  # noqa: E402

MAC_IFCONFIG = """lo0: flags=8049<UP,LOOPBACK,RUNNING,MULTICAST> mtu 16384
\toptions=1203<RXCSUM,TXCSUM,TXSTATUS,SW_TIMESTAMP>
\tinet 127.0.0.1 netmask 0xff000000
\tinet6 ::1 prefixlen 128
gif0: flags=8010<POINTOPOINT,MULTICAST> mtu 1280
en1: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500
\tinet 172.20.3.4 netmask 0xffff0000 broadcast 172.20.255.255
en0: flags=8863<UP,BROADCAST,SMART,RUNNING,SIMPLEX,MULTICAST> mtu 1500
\tether 02:00:00:00:00:01
\tinet6 fe80::1%en0 prefixlen 64 secured scopeid 0x4
\tinet 10.1.0.5 netmask 0xffffff00 broadcast 10.1.0.255
"""


class PayloadTest(unittest.TestCase):
    def test_power_is_fed_back_2100_w(self):
        p = demo_meter.load_payload()
        self.assertEqual(p['Data'][2], -2100.0)
        self.assertNotIn('_source', p)
        # The maker's one-phase shape: seven numbers.
        self.assertEqual(len(p['Data']), 7)
        self.assertTrue(all(isinstance(x, (int, float)) for x in p['Data']))
        # Current follows from the power and the voltage.
        self.assertAlmostEqual(p['Data'][1], 2100 / p['Data'][0], places=2)


class AddressTest(unittest.TestCase):
    def test_home_ranges_as_the_app(self):
        for ok in ['10.0.0.1', '172.16.0.1', '172.31.255.1', '192.168.77.10',
                   '169.254.1.1']:
            self.assertTrue(demo_meter.is_home_ipv4(ok), ok)
        for no in ['127.0.0.1', '172.15.0.1', '172.32.0.1', '8.8.8.8',
                   '192.169.0.1', 'host.local', '', '10.0.0']:
            self.assertFalse(demo_meter.is_home_ipv4(no), no)

    def test_en0_first(self):
        self.assertEqual(demo_meter.pick_address(MAC_IFCONFIG), '10.1.0.5')

    def test_other_interface_without_en0(self):
        text = MAC_IFCONFIG.split('en0:')[0]
        self.assertEqual(demo_meter.pick_address(text), '172.20.3.4')

    def test_only_loopback_or_public(self):
        text = ('lo0: flags=1 mtu 1\n\tinet 127.0.0.1 netmask 0xff000000\n'
                'en0: flags=1 mtu 1\n\tinet 20.1.2.3 netmask 0xffffff00\n')
        self.assertIsNone(demo_meter.pick_address(text))
        self.assertEqual(demo_meter.main(['--pick-address', text]), 1)

    def test_refuses_to_serve_outside_home(self):
        self.assertEqual(demo_meter.main(['--bind', '127.0.0.1']), 2)


class ServerTest(unittest.TestCase):
    def setUp(self):
        # Loopback in the test only: the app itself refuses it.
        self.server = demo_meter.make_server('127.0.0.1', 0)
        self.port = self.server.server_address[1]
        threading.Thread(target=self.server.serve_forever, daemon=True).start()

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()

    def get(self, path):
        return urllib.request.urlopen(
            f'http://127.0.0.1:{self.port}{path}', timeout=5)

    def test_monitorjson(self):
        with self.get('/api/monitorjson') as r:
            self.assertEqual(r.status, 200)
            self.assertEqual(r.headers['Content-Type'], 'application/json')
            body = json.loads(r.read())
        self.assertEqual(body, demo_meter.load_payload())

    def test_anything_else_404(self):
        for path in ['/', '/api/v1/data', '/rpc/EM.GetStatus']:
            with self.assertRaises(urllib.error.HTTPError) as e:
                self.get(path)
            self.assertEqual(e.exception.code, 404)


if __name__ == '__main__':
    unittest.main()
