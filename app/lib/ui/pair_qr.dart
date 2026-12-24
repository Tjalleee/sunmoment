import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:qr/qr.dart';
import 'package:zxing2/qrcode.dart';

import '../feedback/system.dart';
import '../l10n/strings.dart';
import '../sync/household.dart';
import '../sync/invite.dart';
import 'announce.dart' show announce;
import 'theme.dart';

// The pairing code as a QR code, and the camera that reads it on the other
// phone (usability review of 6 November 2026, point 2). Both on the phone:
// the code is drawn here (package qr), the camera's frames are read here
// (package zxing2); nothing goes over the network and no picture is kept.

/// The pairing [code] drawn as a QR code: black on white with a quiet
/// zone, whatever the theme (a scanner needs the contrast).
class PairQr extends StatelessWidget {
  final String code;
  final double size;
  const PairQr({super.key, required this.code, this.size = 220});

  @override
  Widget build(BuildContext context) {
    final image = QrImage(QrCode(
        payload: QrPayload.fromString(code),
        errorCorrectLevel: QrErrorCorrectLevel.medium));
    return Semantics(
      label: S.huisQrLabel,
      image: true,
      child: Container(
        key: const ValueKey('koppel_qr'),
        width: size,
        height: size,
        padding: EdgeInsets.all(size / 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(SunRadii.m),
        ),
        child: CustomPaint(painter: _QrPainter(image)),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  final QrImage image;
  _QrPainter(this.image);

  @override
  void paint(Canvas canvas, Size size) {
    final n = image.moduleCount;
    final cell = size.shortestSide / n;
    final paint = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (image.isDark(y, x)) {
          // A hair larger: no seams between the cells.
          canvas.drawRect(
              Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5),
              paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.image != image;
}

/// One camera frame's brightness (the Y plane): [width] × [height] pixels,
/// [rowStride] bytes per row.
class LumaFrame {
  final Uint8List bytes;
  final int width;
  final int height;
  final int rowStride;
  const LumaFrame(this.bytes, this.width, this.height, this.rowStride);
}

/// Batch UI (P066-0): the least time between two frames sent to
/// [decodeQr] (at most five decodes a second).
const kQrFrameGap = Duration(milliseconds: 200);

/// The text of the QR code in [frame], or null when there is none (or it
/// cannot be read). Runs on another isolate in the app ([compute]).
String? decodeQr(LumaFrame frame) {
  try {
    final source = _LumaSource(frame);
    final bitmap = BinaryBitmap(HybridBinarizer(source));
    return QRCodeReader().decode(bitmap).text;
  } catch (_) {
    return null;
  }
}

/// [LumaFrame] for zxing2: its rows as they are (the Y plane is the
/// brightness already).
class _LumaSource extends LuminanceSource {
  final LumaFrame f;
  _LumaSource(this.f) : super(f.width, f.height);

  @override
  Int8List getRow(int y, Int8List? row) {
    final out = row != null && row.length >= width ? row : Int8List(width);
    final from = y * f.rowStride;
    for (var x = 0; x < width; x++) {
      out[x] = f.bytes[from + x];
    }
    return out;
  }

  @override
  Int8List getMatrix() {
    final out = Int8List(width * height);
    for (var y = 0; y < height; y++) {
      final from = y * f.rowStride;
      for (var x = 0; x < width; x++) {
        out[y * width + x] = f.bytes[from + x];
      }
    }
    return out;
  }
}

/// The camera, full screen, until a pairing code is read: the screen then
/// closes with the code ([Household.codeIn]). The camera is only opened
/// here (Android and iOS ask for the permission at that moment); without
/// it the screen says so and the code can be pasted or typed instead.
/// While the app is in the background the camera is released (the camera
/// plugin leaves that to the app), and opened again on return.
class ScanCodeScreen extends StatefulWidget {
  const ScanCodeScreen({super.key});

  @override
  State<ScanCodeScreen> createState() => _ScanCodeScreenState();
}

class _ScanCodeScreenState extends State<ScanCodeScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  bool _failed = false;
  bool _busy = false;
  bool _done = false;

  /// Fixer 96 (review 245): the camera is there, but its permission is
  /// off. Then the phone's settings, and a new try on return from them.
  bool _denied = false;
  bool _awayDenied = false;

  /// Counts up at every open and release: an open that finishes after a
  /// newer one (or after the screen closed) gives its camera back at once.
  int _session = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_open());
  }

  /// Released for the background: opened again on return.
  bool _released = false;

  /// Group H (round 2): the camera read a QR code that is no link code
  /// (a web address, a wifi code): said once, instead of a camera that
  /// seems to see nothing.
  bool _notCode = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_done) return;
    if (_failed) {
      // Fixer 96 (review 245): back from the phone's settings (the app
      // was hidden, not just a permission dialog): try the camera again.
      if (!_denied) return;
      if (state == AppLifecycleState.hidden ||
          state == AppLifecycleState.paused) {
        _awayDenied = true;
      } else if (state == AppLifecycleState.resumed && _awayDenied) {
        _awayDenied = false;
        setState(() {
          _failed = false;
          _denied = false;
        });
        unawaited(_open());
      }
      return;
    }
    if (state == AppLifecycleState.resumed) {
      if (_released) {
        _released = false;
        unawaited(_open());
      }
    } else {
      // Not while it opens: the permission dialog makes the app inactive
      // too, and must not be asked twice.
      _release();
    }
  }

  /// Gives the camera back: off the screen first, then disposed.
  void _release() {
    final c = _camera;
    if (c == null) return;
    _session++;
    _released = true;
    setState(() => _camera = null);
    unawaited(c.dispose().catchError((Object _) {}));
  }

  Future<void> _open() async {
    final session = ++_session;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', null);
      final back = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first);
      final c = CameraController(back, ResolutionPreset.medium,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.yuv420);
      await c.initialize();
      if (!mounted || session != _session || _done) {
        await c.dispose();
        return;
      }
      setState(() => _camera = c);
      await c.startImageStream(_frame);
    } catch (e) {
      // No camera, or no permission: paste or type the code. (Released
      // while it opened: nothing is wrong.)
      if (mounted && session == _session) {
        setState(() {
          _failed = true;
          _denied = e is CameraException && _permissionCodes.contains(e.code);
        });
      }
    }
  }

  /// Fixer 96 (review 245): the camera plugin's codes for a camera
  /// permission that is off (camera_avfoundation, camera_android_camerax).
  static const _permissionCodes = {
    'CameraAccessDenied',
    'CameraAccessDeniedWithoutPrompt',
    'CameraAccessRestricted',
  };

  /// Batch UI (P066-0): when the last frame went to the decoder. At most
  /// one frame per [kQrFrameGap]: a decode per camera frame kept one or
  /// two cores busy on a cheap phone (a stuttering preview, a warm phone)
  /// while two phones are held still to pair.
  DateTime? _lastSent;

  Future<void> _frame(CameraImage image) async {
    if (_busy || _done || image.planes.isEmpty) return;
    final now = DateTime.now();
    final last = _lastSent;
    if (last != null && now.difference(last) < kQrFrameGap) return;
    _lastSent = now;
    _busy = true;
    try {
      final y = image.planes.first;
      final text = await compute(
          decodeQr,
          LumaFrame(Uint8List.fromList(y.bytes), image.width, image.height,
              y.bytesPerRow));
      // SAFE-PAIR: an invite (SM2) or an older link code (SM1).
      final code = text == null
          ? null
          : InviteCode.codeIn(text) ?? Household.codeIn(text);
      if (text != null && code == null && !_notCode && mounted) {
        setState(() => _notCode = true);
        announce(context, S.hScanGeenCode);
      }
      if (code != null && !_done && mounted) {
        _done = true;
        await _camera?.stopImageStream().catchError((Object _) {});
        if (mounted) Navigator.of(context).pop(code);
      }
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session++;
    unawaited(_camera?.dispose().catchError((Object _) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = _camera;
    return Scaffold(
      appBar: AppBar(title: Text(S.huisScan)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  _denied
                      ? S.huisCameraUit
                      : _failed
                          ? S.huisGeenCamera
                          : _notCode
                              ? S.hScanGeenCode
                              : S.huisScanUitleg,
                  key: const ValueKey('scan_tekst'),
                  style: theme.textTheme.bodyLarge),
              const SizedBox(height: 16),
              if (!_failed)
                Expanded(
                  child: c == null
                      // Review-N2454 (19 Dec 2026): heard while it starts.
                      ? Center(
                          child: CircularProgressIndicator(
                              semanticsLabel: S.winkelBezig))
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(SunRadii.m),
                          child: Center(child: CameraPreview(c)),
                        ),
                ),
              if (_denied) ...[
                FilledButton(
                  key: const ValueKey('scan_instellingen'),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: SystemChannel.openAppSettings,
                  child: Text(S.openAppInstellingen),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                      MaterialLocalizations.of(context).backButtonTooltip),
                ),
              ] else if (_failed)
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                      MaterialLocalizations.of(context).backButtonTooltip),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
