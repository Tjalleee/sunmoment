# Widget render tool

Renders the home-screen widget as Android draws it (the real layouts and
`SunMomentWidgetViews.kt`, through RemoteViews, with layoutlib via
[Paparazzi](https://github.com/cashapp/paparazzi)), without an emulator.

    tool/widget_render/render.sh      # ±10 min the first time (downloads)

Result: `build/board_<light|dark>_<1.0|1.3>.png`, one row per text (nl, de
and long stand-ins for fi, hu, el, ja; a low-sun day; the trial lock), one
column per size in dp (`sizes` in `Samples.kt`). The layout per size is
picked as Android 12+ does (`pick` in `WidgetRenderTest.kt`).

A separate Gradle project: the app's `android/` build does not include it,
so `flutter build` is not affected.
