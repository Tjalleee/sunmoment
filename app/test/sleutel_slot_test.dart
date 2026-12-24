// Masterplan P5 (review 16, B6): a secure store that cannot be read just
// now is not "no token": the app does not ask to link the meter again.
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/readers/homewizard_v2.dart';
import 'package:sunmoment/l10n/strings.dart';

/// A keystore that is locked: every read fails.
class _Locked implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation i) => i.memberName == #read
      ? Future<String?>.error(PlatformException(code: 'locked'))
      : super.noSuchMethod(i);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('no token: null; a locked store: an error, not null', () async {
    expect(await const DeviceSecrets().read('5c2fafaabbcc'), isNull);
    await expectLater(DeviceSecrets(_Locked()).read('5c2fafaabbcc'),
        throwsA(isA<DeviceSecretsUnreadable>()));
  });

  test('the reader: locked store is a passing fault, no token is expired',
      () async {
    Future<DeviceFault?> faultOf(DeviceSecrets secrets) async {
      try {
        await HomeWizardV2Reader('192.168.1.20',
                serial: '5c2fafaabbcc', secrets: secrets)
            .read();
      } on DeviceException catch (e) {
        return e.fault;
      }
      return null;
    }

    expect(await faultOf(DeviceSecrets(_Locked())),
        DeviceFault.secretUnreadable);
    expect(await faultOf(const DeviceSecrets()), DeviceFault.expired);
  });

  test('the error never carries a token; the words in every language', () {
    expect(const DeviceSecretsUnreadable('PlatformException').toString(),
        'DeviceSecretsUnreadable(PlatformException)');
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.koppelSleutelNietGelezen, isNot(S.koppelSleutelWeg));
    }
    useLanguage(AppLanguage.nl);
  });
}
