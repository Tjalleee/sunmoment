import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/ui/today/today_controller.dart';

// Review (Dec 2026, ronde 3): "Geen verbinding" only for a real network
// failure; a parse error or unusable answer is the source's, not the user's.
void main() {
  test('only a network failure counts as "no connection"', () {
    expect(isNetworkFailure(const SocketException('x')), isTrue);
    expect(isNetworkFailure(http.ClientException('x')), isTrue);
    expect(isNetworkFailure(TimeoutException('x')), isTrue);
    expect(isNetworkFailure(const FormatException('x')), isFalse);
    expect(isNetworkFailure(WeatherUnavailable('x')), isFalse);
    expect(isNetworkFailure(StateError('x')), isFalse);
  });
}
