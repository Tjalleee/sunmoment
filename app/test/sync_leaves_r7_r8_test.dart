// Review-R7 / Review-R8 (reviewrepo, 15 december 2026): old household slots
// that still have to go from the server.
// R8: one sync run spends at most [leavesBudget] on them.
// R7: a leave added while they are being cleared is not lost.
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';

const url = 'https://sync.example.dev';

/// A slot number as the app makes them (32 hex digits): [d] repeated.
PendingLeave leave(String d) => (
      id: '00000000aaaaaaaaaaaaaaaaaaaaaaaa',
      device: d * 32,
      token: 't$d',
      note: null
    );

String slot(http.BaseRequest r) => r.url.pathSegments.last[0];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    resetSyncThrottle();
    leavesBudget = const Duration(seconds: 20);
  });
  tearDown(() => leavesBudget = const Duration(seconds: 20));

  test('R7: a leave added while the old ones are cleared stays', () async {
    await Household.setPendingLeaves([leave('a'), leave('b')]);
    final client = MockClient((r) async {
      if (r.method == 'DELETE' && slot(r) == 'a') {
        // Meanwhile the other isolate adds one.
        await Household.setPendingLeaves(
            [...await Household.pendingLeaves(), leave('c')]);
      }
      return r.method == 'DELETE'
          ? http.Response('', 204)
          : http.Response('{"devices":{}}', 200);
    });
    await syncHousehold(url: url, client: client, force: true);
    expect([for (final p in await Household.pendingLeaves()) p.device[0]], ['c']);
  });

  test('R8: past the budget the rest waits for the next run', () async {
    await Household.setPendingLeaves([leave('a'), leave('b'), leave('d')]);
    leavesBudget = const Duration(milliseconds: 40);
    final asked = <String>[];
    final client = MockClient((r) async {
      if (r.method == 'DELETE') {
        asked.add(slot(r));
        await Future<void>.delayed(const Duration(milliseconds: 80));
        return http.Response('', 204);
      }
      return http.Response('{"devices":{}}', 200);
    });
    await syncHousehold(url: url, client: client, force: true);
    expect(asked, ['a'], reason: 'one try, then the budget is spent');
    expect([for (final p in await Household.pendingLeaves()) p.device[0]],
        ['b', 'd']);
    // The next run goes on where this one stopped.
    leavesBudget = const Duration(seconds: 20);
    resetSyncThrottle();
    await syncHousehold(url: url, client: client, force: true);
    expect(await Household.pendingLeaves(), isEmpty);
  });

  test('R8: a slot that fails stays, the others go', () async {
    await Household.setPendingLeaves([leave('a'), leave('b')]);
    final client = MockClient((r) async => r.method != 'DELETE'
        ? http.Response('{"devices":{}}', 200)
        : slot(r) == 'a'
            ? throw http.ClientException('offline')
            : http.Response('', 204));
    await syncHousehold(url: url, client: client, force: true);
    expect([for (final p in await Household.pendingLeaves()) p.device[0]], ['a']);
  });
}
