import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../feedback/system.dart' show SystemChannel;

/// Android 15 (target SDK 35 and up) draws every app edge to edge: the
/// screens run behind the status bar and the navigation bar. MainActivity
/// turns it on for older Android too (WindowCompat.enableEdgeToEdge), so
/// the app looks the same everywhere; the screens keep their controls out
/// from under the bars (SafeArea, the lists' bottom padding, ContentWidth).
///
/// The bars' colours are not set here: the window keeps them transparent
/// (MainActivity). Only the icons follow the app's light or dark look, so
/// the clock and the buttons stay readable. Before Android 8 the
/// navigation buttons are always white: [SystemBars] paints a dark veil
/// behind them ([navigationScrim]). Since 24-12-2026 that veil is drawn
/// here, not with the deprecated Window.setNavigationBarColor (Play's
/// edge-to-edge warning on 1.0.33).
SystemUiOverlayStyle systemBarsStyle(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final icons = dark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    // Android: the colour of the icons.
    statusBarIconBrightness: icons,
    // iOS: the brightness of what stands behind the status bar.
    statusBarBrightness: brightness,
    systemNavigationBarIconBrightness: icons,
    // The app bar paints behind the status bar itself: no grey veil.
    systemStatusBarContrastEnforced: false,
    // With three buttons, Android puts a soft veil behind them when the
    // list scrolls under them; the gesture line needs none.
    systemNavigationBarContrastEnforced: true,
  );
}

/// The style for the whole screen (MaterialApp.builder), in the theme's
/// brightness. App bars carry the same style (theme.dart), so a screen
/// with or without one gets the same icons.
class SystemBars extends StatelessWidget {
  final Widget child;
  const SystemBars({super.key, required this.child});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBarsStyle(Theme.of(context).brightness),
        child: ValueListenableBuilder<bool>(
          valueListenable: navigationScrim,
          builder: (context, scrim, child) =>
              scrim ? NavigationScrim(child: child!) : child!,
          child: child,
        ),
      );
}

/// The colour of the veil behind the always-white navigation buttons
/// before Android 8, as androidx.activity's enableEdgeToEdge() uses.
const kNavigationScrim = Color(0x801B1B1B);

/// True on Android 7 (SDK 24 and 25), set by [enableEdgeToEdge].
final navigationScrim = ValueNotifier<bool>(false);

/// Whether a phone with this SDK level needs [NavigationScrim]. 0 is
/// unknown (no veil).
bool needsNavigationScrim(int sdk) => sdk > 0 && sdk < 26;

/// [child] with a dark veil over the strip of the navigation bar (its
/// height in [MediaQueryData.viewPadding]). Painted in front, so taps go
/// through to the child.
class NavigationScrim extends StatelessWidget {
  final Widget child;
  const NavigationScrim({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.maybeViewPaddingOf(context) ?? EdgeInsets.zero;
    if (pad.bottom <= 0) return child;
    return CustomPaint(
      foregroundPainter: _ScrimPainter(pad.bottom),
      child: child,
    );
  }
}

class _ScrimPainter extends CustomPainter {
  final double height;
  const _ScrimPainter(this.height);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
      Rect.fromLTWH(0, size.height - height, size.width, height),
      Paint()..color = kNavigationScrim);

  // Never hit: the veil takes no taps.
  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_ScrimPainter old) => old.height != height;
}

/// At the start (main): Flutter draws behind the bars on Android, as the
/// window does (MainActivity). Never in the way of the start.
Future<void> enableEdgeToEdge() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  } catch (_) {
    // The bars stay as the window set them.
  }
  try {
    final info = await SystemChannel.appInfo();
    navigationScrim.value = needsNavigationScrim(info.sdk);
  } catch (_) {
    // Unknown: no veil.
  }
}
