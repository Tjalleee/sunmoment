// A small fake notification store for tests (review 6, §21.2, R6-A): it
// really keeps what `zonedSchedule`, `show` and `cancel` do, so
// `pendingNotificationRequests` and `getActiveNotifications` answer as a
// phone would. Before, tests answered "nothing waits" almost everywhere,
// and the path "a message already waits" (review 6, §1.1) was never run.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeNotificationStore {
  /// Waiting to be delivered, by id: the arguments of `zonedSchedule`.
  final pending = <int, Map<Object?, Object?>>{};

  /// Delivered and still shown, by id.
  final active = <int, Map<Object?, Object?>>{};

  /// Every call, in order.
  final calls = <MethodCall>[];

  void install() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dexterous.com/flutter/local_notifications'),
            handle);
  }

  /// Answers [call] from the store (for a subclass with more answers).
  Future<Object?> handle(MethodCall call) async {
    calls.add(call);
    final a = call.arguments;
    switch (call.method) {
      case 'initialize':
        return true;
      case 'zonedSchedule':
        pending[(a as Map)['id'] as int] = Map.of(a);
      case 'show':
        active[(a as Map)['id'] as int] = Map.of(a);
      case 'cancel':
        // Android sends {id, tag}, iOS the id itself.
        final id = a is Map ? a['id'] as int : a as int;
        pending.remove(id);
        active.remove(id);
      case 'pendingNotificationRequests':
        return [for (final e in pending.entries) _row(e.key, e.value)];
      case 'getActiveNotifications':
        return [for (final e in active.entries) _row(e.key, e.value)];
    }
    return null;
  }

  static Map<String, Object?> _row(int id, Map<Object?, Object?> a) => {
        'id': id,
        'title': a['title'],
        'body': a['body'],
        'payload': a['payload'],
      };

  /// The phone shows the waiting message [id].
  void deliver(int id) => active[id] = pending.remove(id)!;

  /// When the waiting message [id] goes out ('2027-06-15T07:30:00').
  String? at(int id) => pending[id]?['scheduledDateTime'] as String?;

  int count(String method, int id) => calls.where((c) {
        if (c.method != method) return false;
        final a = c.arguments;
        return (a is Map ? a['id'] : a) == id;
      }).length;
}
