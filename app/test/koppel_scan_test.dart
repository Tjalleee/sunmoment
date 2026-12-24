// Scanning a housemate's pairing code (lib/ui/pair_qr.dart): the camera
// is given back in the background and when the screen closes.
import 'dart:async';

// ignore: depend_on_referenced_packages
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/pair_qr.dart';

class _FakeCamera extends CameraPlatform {
  /// Throws as a denied permission does.
  bool denied;
  _FakeCamera({this.denied = false});
  int created = 0;
  int disposed = 0;
  final _init = StreamController<CameraInitializedEvent>.broadcast();
  @override
  Future<List<CameraDescription>> availableCameras() async => const [
        CameraDescription(
            name: 'back',
            lensDirection: CameraLensDirection.back,
            sensorOrientation: 90)
      ];
  @override
  Future<int> createCameraWithSettings(
      CameraDescription d, MediaSettings? s) async => ++created;
  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int id) => _init.stream;
  @override
  Stream<CameraErrorEvent> onCameraError(int id) =>
      StreamController<CameraErrorEvent>().stream;
  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream.empty();
  @override
  Future<void> initializeCamera(int id,
      {ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown}) async {
    if (denied) throw CameraException('CameraAccessDenied', null);
    scheduleMicrotask(() => _init.add(CameraInitializedEvent(id, 640, 480,
        ExposureMode.auto, true, FocusMode.auto, true)));
  }
  @override
  Stream<CameraImageData> onStreamedFrameAvailable(int id,
          {CameraImageStreamOptions? options}) =>
      const Stream.empty();
  @override
  bool supportsImageStreaming() => true;
  @override
  Widget buildPreview(int id) => const SizedBox();
  @override
  Future<void> dispose(int id) async => disposed++;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
  }
}

void _background(WidgetTester t) {
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
}

void _back(WidgetTester t) {
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() =>
      TestWidgetsFlutterBinding.instance
          .handleAppLifecycleStateChanged(AppLifecycleState.resumed));

  testWidgets(
      'the camera is released in the background and opened again on return',
      (t) async {
    final fake = _FakeCamera();
    CameraPlatform.instance = fake;
    await t.pumpWidget(const MaterialApp(home: ScanCodeScreen()));
    await _settle(t);
    expect(fake.created, 1);
    _background(t);
    await _settle(t);
    expect(fake.disposed, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    _back(t);
    await _settle(t);
    expect(fake.created, 2);
    expect(fake.disposed, 1);
    // Closing the screen releases it too.
    await t.pumpWidget(const MaterialApp(home: SizedBox()));
    await _settle(t);
    expect(fake.disposed, 2);
  });

  testWidgets('without permission: the text says so, nothing is held',
      (t) async {
    final fake = _FakeCamera(denied: true);
    CameraPlatform.instance = fake;
    await t.pumpWidget(const MaterialApp(home: ScanCodeScreen()));
    await _settle(t);
    // Fixer 96 (review 245): the permission is off, the camera is fine:
    // the text says so, with a way to the phone's settings.
    expect(find.text(S.huisCameraUit), findsOneWidget);
    expect(find.text(S.huisGeenCamera), findsNothing);
    expect(find.byKey(const ValueKey('scan_instellingen')), findsOneWidget);
    // The permission dialog makes the app inactive; that asks no second
    // time.
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(t);
    expect(fake.created, 1);
    // Back from the phone's settings with the camera on: a new try.
    fake.denied = false;
    _background(t);
    await _settle(t);
    _back(t);
    await _settle(t);
    expect(fake.created, 2);
    expect(find.text(S.huisCameraUit), findsNothing);
    expect(find.text(S.huisScanUitleg), findsOneWidget);
  });
}
