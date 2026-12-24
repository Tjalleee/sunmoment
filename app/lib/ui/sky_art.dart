import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../config.dart' show newLookEnabled;
import 'theme.dart';

// Small drawings, no image files: the day's sky on Today and the sun over a
// solar field on the first page of the setup. Decoration only: screen readers
// skip them (the words next to them say it).

/// A sun, a sun behind a cloud, or clouds, for the day's card.
class SkyArt extends StatelessWidget {
  final SkyMood mood;
  final double size;

  /// Clouds on a plain card instead of on the sky: a little darker, so a
  /// white cloud does not vanish.
  final bool onCard;
  const SkyArt(
      {super.key, required this.mood, this.size = 72, this.onCard = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var tones = SkyTones.of(mood, theme.brightness);
    if (onCard && theme.brightness == Brightness.light) {
      tones = SkyTones(
          top: tones.top,
          bottom: tones.bottom,
          glow: const Color(0xFF7C8A9C),
          edge: tones.edge,
          cloud: const Color(0xFFB4BFCC));
    }
    // BACKLOG-UI (review 6, §16.7, kNewLook): on the light sky the clouds
    // were white on almost white (1.26:1): the back cloud slate, the
    // front cloud white with a thin rim below.
    final crisp = newLookEnabled &&
        !onCard &&
        theme.brightness == Brightness.light;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _SkyPainter(
              mood: mood,
              sun: SunColors.of(context).sun,
              tones: tones,
              dark: theme.brightness == Brightness.dark,
              backCloud: crisp ? const Color(0xFF7C8A9C) : null,
              cloudRim: crisp ? const Color(0xFFB4BFCC) : null),
        ),
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  final SkyMood mood;
  final Color sun;
  final SkyTones tones;
  final bool dark;

  /// BACKLOG-UI (§16.7): the back cloud's own colour, and a rim under
  /// the front cloud; null: as before.
  final Color? backCloud;
  final Color? cloudRim;
  _SkyPainter(
      {required this.mood,
      required this.sun,
      required this.tones,
      required this.dark,
      this.backCloud,
      this.cloudRim});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    switch (mood) {
      case SkyMood.sunny:
        final c = Offset(s * 0.5, s * 0.5);
        _sun(canvas, c, s * 0.24, glow: s * 0.5);
        // Verfijning 2026-11: eight soft rays, long and short in turn,
        // finer, and fading as they leave the sun (light, not spokes).
        final inner = s * 0.33;
        for (var i = 0; i < 8; i++) {
          final d = Offset(cos(i * pi / 4 + pi / 8), sin(i * pi / 4 + pi / 8));
          final outer = s * (i.isEven ? 0.43 : 0.395);
          final from = c + d * inner, to = c + d * outer;
          canvas.drawLine(
              from,
              to,
              Paint()
                ..strokeWidth = max(1.25, s * 0.03)
                ..strokeCap = StrokeCap.round
                // Fixer 100: the gradient runs from the sun outwards on
                // every ray (a default LinearGradient ran left to right).
                ..shader = ui.Gradient.linear(from, to, [
                  sun.withValues(alpha: 0.75),
                  sun.withValues(alpha: 0.35),
                ]));
        }
      case SkyMood.mixed:
        _sun(canvas, Offset(s * 0.62, s * 0.38), s * 0.2, glow: s * 0.4);
        _cloud(canvas, Offset(s * 0.42, s * 0.66), s * 0.62, tones.cloud,
            rim: cloudRim);
      case SkyMood.grey:
        _cloud(canvas, Offset(s * 0.62, s * 0.4), s * 0.5,
            backCloud ??
                Color.lerp(tones.cloud, tones.glow, dark ? 0.35 : 0.45)!);
        _cloud(canvas, Offset(s * 0.42, s * 0.66), s * 0.66, tones.cloud,
            rim: cloudRim);
    }
  }

  void _sun(Canvas canvas, Offset c, double r, {required double glow}) {
    // Verfijning 2026-11: the glow falls off in two steps, as light does,
    // instead of one straight fade.
    final a = dark ? 0.32 : 0.38;
    canvas.drawCircle(
      c,
      glow,
      Paint()
        ..shader = RadialGradient(colors: [
          sun.withValues(alpha: a),
          sun.withValues(alpha: a * 0.4),
          sun.withValues(alpha: 0),
        ], stops: const [
          0.3,
          0.6,
          1
        ]).createShader(Rect.fromCircle(center: c, radius: glow)),
    );
    final disc = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        // Light at the top, amber below: the sun of the app icon.
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(sun, const Color(0xFFFFE9A8), 0.45)!, sun],
        ).createShader(disc),
    );
    _sunDetail(canvas, c, r);
  }

  /// Verfijning 2026-11: a soft highlight in the sun's upper half and a
  /// hairline of deeper amber along its lower edge, so the disc reads as
  /// a body of light, not a flat dot. Also used by the horizon picture.
  static void _sunDetail(Canvas canvas, Offset c, double r) {
    final hi = c - Offset(0, r * 0.38);
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(
        hi,
        r * 0.7,
        Paint()
          ..shader = RadialGradient(colors: [
            Colors.white.withValues(alpha: 0.2),
            Colors.white.withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: hi, radius: r * 0.7)));
    canvas.restore();
    canvas.drawCircle(
        c,
        r - 0.4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(0.8, r * 0.05)
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0x00D97706),
              const Color(0x00D97706),
              const Color(0x55D97706),
            ],
            stops: const [0, 0.5, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)));
  }

  /// A soft cloud [w] wide, centred on [c].
  void _cloud(Canvas canvas, Offset c, double w, Color color, {Color? rim}) {
    final h = w * 0.42;
    final left = c.dx - w / 2, bottom = c.dy + h / 2;
    // Verfijning 2026-11: a fuller silhouette (a pill base and three
    // lobes of different size, the largest off-centre), so the cloud
    // reads as drawn rather than built from blocks.
    final path = Path()
      ..addRRect(RRect.fromLTRBR(left, bottom - h * 0.5, left + w, bottom,
          Radius.circular(h * 0.25)))
      ..addOval(Rect.fromCircle(
          center: Offset(left + w * 0.24, bottom - h * 0.42), radius: h * 0.3))
      ..addOval(Rect.fromCircle(
          center: Offset(left + w * 0.47, bottom - h * 0.6), radius: h * 0.48))
      ..addOval(Rect.fromCircle(
          center: Offset(left + w * 0.73, bottom - h * 0.46), radius: h * 0.34));
    // A faint shadow under it: a white cloud on a pale sky still reads.
    canvas.drawPath(
        path.shift(Offset(0, w * 0.03)),
        Paint()
          ..color = Colors.black.withValues(alpha: dark ? 0.25 : 0.07)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.03));
    // §16.7: a 1 dp rim along the bottom (the cloud drawn over it).
    if (rim != null) {
      canvas.drawPath(path.shift(const Offset(0, 1)), Paint()..color = rim);
    }
    canvas.drawPath(path, Paint()..color = color);
    // Verfijning 2026-11: a little volume: the lobes lit from above, the
    // base a touch deeper (a few per cent, the cloud's own colour kept).
    final box = Rect.fromLTRB(left, bottom - h * 1.1, left + w, bottom);
    canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: dark ? 0.12 : 0.0),
              Colors.white.withValues(alpha: 0),
              Colors.black.withValues(alpha: dark ? 0.08 : 0.035),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(box));
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.mood != mood ||
      old.sun != sun ||
      old.dark != dark ||
      old.backCloud != backCloud ||
      old.cloudRim != cloudRim;
}


/// The brand's colours (the app icon, "Horizon"): an amber sun over a navy
/// solar field. The icon (test_screenshots/icon_render_test.dart) and the
/// intro picture below use the same ones.
class BrandColors {
  static const sunHi = Color(0xFFFCC447);
  static const sun = Color(0xFFF59E0B);
  static const field = Color(0xFF23507F);
  static const fieldDeep = Color(0xFF102741);
  static const line = Color(0xFF3A6898);
  static const lineLit = Color(0xFFF9C76A);
  static const skyTop = Color(0xFFCFE2F4);
  static const skyLow = Color(0xFFFAEFD9);
}

/// The first page of the setup: the sun rising over the curved edge of a
/// solar field (the app icon, wide). It rises once, in about 1.6 s, while
/// the sky goes from dawn to day; then its light spreads over the panels.
/// Without animations it is simply there.
class HorizonArt extends StatefulWidget {
  const HorizonArt({super.key});

  @override
  State<HorizonArt> createState() => _HorizonArtState();
}

class _HorizonArtState extends State<HorizonArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));
  late final CurvedAnimation _t =
      CurvedAnimation(parent: _controller, curve: Curves.easeOut);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _controller.value = 1;
    } else if (!_started) {
      _controller.forward();
    }
    _started = true;
  }

  @override
  void dispose() {
    _t.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: LayoutBuilder(builder: (context, box) {
        final w = box.hasBoundedWidth ? box.maxWidth : 360.0;
        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            width: w,
            // About 2.1 : 1, like the app icon's field seen wide.
            // Lying down (landscape) at most a fifth or so of the screen's
            // height, so that the title and the question stay in view.
            height: min((w / 2.1).clamp(120.0, 260.0), _landscapeCap(context)),
            child: RepaintBoundary(
              child: CustomPaint(painter: HorizonPainter(_t, dark: dark)),
            ),
          ),
        );
      }),
    );
  }
}

/// [HorizonArt]'s greatest height: lying down about a fifth of the
/// screen's height; standing up no limit (its own 2.1 : 1 shape).
double _landscapeCap(BuildContext context) {
  final screen = MediaQuery.sizeOf(context);
  return screen.width > screen.height
      ? max(80.0, screen.height * 0.22)
      : double.infinity;
}

/// Paints the horizon picture at progress [t] (0 = dawn, 1 = the final
/// frame). Also used for the store's feature graphic.
class HorizonPainter extends CustomPainter {
  final Animation<double> t;
  final bool dark;

  /// Where the sun stands, as a part of the width.
  final double sunX;
  HorizonPainter(this.t, {this.dark = false, this.sunX = 0.5})
      : super(repaint: t);

  /// The top of the horizon, as a part of the height.
  static const horizon = 0.64;

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) =>
      draw(canvas, size, t.value, dark: dark, sunX: sunX);

  static void draw(Canvas canvas, Size size, double t,
      {bool dark = false, double sunX = 0.5, double horizonY = horizon}) {
    final w = size.width, h = size.height;
    final rise = Curves.easeInOut.transform(_seg(t, 0, 0.75));
    final light = _seg(t, 0.2, 1);
    final hy = h * horizonY;
    final bigR = w * 1.9;
    final cx = w * sunX;
    final arcC = Offset(cx, hy + bigR);

    // The sky: dawn to day. In the dark theme a night sky with a warm
    // glow at the horizon, so the field still stands out.
    final top = dark
        ? Color.lerp(const Color(0xFF0A1420), const Color(0xFF12223A), rise)!
        : Color.lerp(const Color(0xFFB7CDE6), BrandColors.skyTop, rise)!;
    final low = dark
        ? Color.lerp(const Color(0xFF4A2E17), const Color(0xFF3B3022), rise)!
        : Color.lerp(const Color(0xFFF6CF9C), BrandColors.skyLow, rise)!;
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, low],
          ).createShader(Rect.fromLTRB(0, 0, w, hy)));
    // Verfijning 2026-11: a band of haze just above the horizon, where
    // the air is thickest and catches the light.
    final haze = Rect.fromLTRB(0, hy - h * 0.2, w, h);
    final hazeColor = (dark ? const Color(0xFF6B4A26) : Colors.white)
        .withValues(alpha: dark ? 0.22 : 0.45);
    canvas.drawRect(
        haze,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [low.withValues(alpha: 0), hazeColor, hazeColor],
            // Clear sky above, the haze at the horizon, and the same
            // below it where the field curves away at the sides.
            stops: [0, h * 0.2 / haze.height, 1],
          ).createShader(haze));

    // The sun with its halo, behind the horizon; a thin gap of sky
    // between the two.
    final r = h * 0.14;
    final sc = Offset(cx, hy + r * 1.05 + (-r * 2.6) * rise);
    final glow = r * 3;
    final ga = dark ? 0.26 : 0.32;
    // Verfijning 2026-11: a second, wide and very faint glow, so the
    // light reaches into the whole sky instead of stopping at a ring.
    final wide = r * 6;
    canvas.drawCircle(
        sc,
        wide,
        Paint()
          ..shader = RadialGradient(colors: [
            BrandColors.sun.withValues(alpha: (dark ? 0.08 : 0.1) * rise),
            BrandColors.sun.withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: sc, radius: wide)));
    canvas.drawCircle(
        sc,
        glow,
        Paint()
          ..shader = RadialGradient(colors: [
            BrandColors.sun.withValues(alpha: ga),
            BrandColors.sun.withValues(alpha: ga * 0.35),
            BrandColors.sun.withValues(alpha: 0),
          ], stops: const [
            0,
            0.45,
            1
          ]).createShader(Rect.fromCircle(center: sc, radius: glow)));
    canvas.save();
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: arcC, radius: bigR + h * 0.016)));
    canvas.drawCircle(
        sc,
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [BrandColors.sunHi, BrandColors.sun],
          ).createShader(Rect.fromCircle(center: sc, radius: r)));
    _SkyPainter._sunDetail(canvas, sc, r);
    canvas.restore();

    // The field: a panel grid that bends with the horizon.
    final ground = Path()..addOval(Rect.fromCircle(center: arcC, radius: bigR));
    canvas.drawPath(
        ground,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [Color(0xFF1C4170), Color(0xFF0E1F36)]
                : const [BrandColors.field, BrandColors.fieldDeep],
          ).createShader(Rect.fromLTRB(0, hy, w, h)));
    canvas.save();
    canvas.clipPath(ground);
    // The sun's reflection spreads over the panels…
    final refl = h * 0.42;
    canvas.drawRect(
        Rect.fromLTWH(0, hy - 4, w, h),
        Paint()
          ..shader = RadialGradient(colors: [
            BrandColors.sun.withValues(alpha: 0.42 * light),
            BrandColors.sun.withValues(alpha: 0.12 * light),
            BrandColors.sun.withValues(alpha: 0),
          ], stops: const [
            0,
            0.45,
            1
          ]).createShader(
              Rect.fromCircle(center: Offset(cx, hy), radius: refl)));
    // …and the grid lights up from the horizon outwards.
    final lineBase = dark ? const Color(0xFF305A88) : BrandColors.line;
    final lit = w * (0.06 + 0.30 * light);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(0.75, w / 480)
      ..shader = RadialGradient(colors: [
        Color.lerp(const Color(0xFF4373A6), BrandColors.lineLit, light)!,
        lineBase,
      ]).createShader(Rect.fromCircle(center: Offset(cx, hy), radius: lit));
    var d = h * 0.028;
    var step = h * 0.05;
    while (d < h) {
      canvas.drawCircle(arcC, bigR - d, line);
      d += step;
      step *= 1.6;
    }
    final vp = Offset(cx, hy - h * 0.16);
    final n = (18 * max(cx, w - cx) / w).ceil();
    for (var i = -n; i <= n; i++) {
      final bottom = Offset(cx + i * w * 0.15, h * 1.2);
      final dir = bottom - vp;
      final ts = (hy - vp.dy) / dir.dy;
      canvas.drawLine(vp + dir * ts, bottom, line);
    }
    // Verfijning 2026-11: aerial perspective: the far rows of panels sit
    // in a little of the sky's haze, so the field has depth.
    final far = Rect.fromLTRB(0, hy - h * 0.02, w, hy + h * 0.16);
    canvas.drawRect(
        far,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              low.withValues(alpha: dark ? 0.18 : 0.3),
              low.withValues(alpha: 0),
            ],
          ).createShader(far));
    canvas.restore();
    // …and the horizon's edge catches the light: a hairline, brightest
    // under the sun, gone towards the sides.
    canvas.drawCircle(
        arcC,
        bigR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, h * 0.008)
          ..shader = RadialGradient(colors: [
            BrandColors.sunHi.withValues(alpha: 0.35 + 0.5 * light),
            BrandColors.sunHi.withValues(alpha: 0),
          ]).createShader(
              Rect.fromCircle(center: Offset(cx, hy), radius: w * 0.45)));
  }

  @override
  bool shouldRepaint(HorizonPainter old) =>
      old.t != t || old.dark != dark || old.sunX != sunX;
}

/// Aesthetic round (16 Nov 2026), behind kNewLook: the app icon drawn
/// small (the sun over the curved solar field, on the dawn sky), for
/// beside the app's name on Today. The same colours as the icon
/// ([BrandColors]), so the app and its icon read as one. Decoration only.
class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(painter: const _BrandMarkPainter()),
        ),
      );
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final box = RRect.fromRectAndRadius(
        Offset.zero & size, Radius.circular(s * 0.24));
    canvas.save();
    canvas.clipRRect(box);
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [BrandColors.skyTop, BrandColors.skyLow],
          ).createShader(Offset.zero & size));
    final hy = s * 0.62;
    final bigR = s * 1.9;
    final arcC = Offset(s / 2, hy + bigR);
    final sc = Offset(s / 2, hy - s * 0.1);
    final r = s * 0.24;
    // Verfijning 2026-11: a faint halo, as on the horizon picture.
    canvas.drawCircle(
        sc,
        r * 1.9,
        Paint()
          ..shader = RadialGradient(colors: [
            BrandColors.sun.withValues(alpha: 0.3),
            BrandColors.sun.withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: sc, radius: r * 1.9)));
    canvas.drawCircle(
        sc,
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [BrandColors.sunHi, BrandColors.sun],
          ).createShader(Rect.fromCircle(center: sc, radius: r)));
    _SkyPainter._sunDetail(canvas, sc, r);
    // A thin line of sky between the sun and the field, as on the icon.
    canvas.drawCircle(arcC, bigR + s * 0.035,
        Paint()..color = BrandColors.skyLow);
    final ground = Path()
      ..addOval(Rect.fromCircle(center: arcC, radius: bigR));
    canvas.drawPath(
        ground,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [BrandColors.field, BrandColors.fieldDeep],
          ).createShader(Rect.fromLTRB(0, hy, s, s)));
    canvas.clipPath(ground);
    final line = Paint()
      ..style = PaintingStyle.stroke
      // Verfijning 2026-11: finer lines (they were heavy at 64 dp).
      ..strokeWidth = max(0.75, s / 40)
      ..color = BrandColors.lineLit.withValues(alpha: 0.75);
    canvas.drawCircle(arcC, bigR - s * 0.12, line);
    for (final dx in [-0.42, 0.0, 0.42]) {
      canvas.drawLine(Offset(s / 2 + dx * s * 0.35, hy),
          Offset(s / 2 + dx * s * 1.2, s), line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BrandMarkPainter old) => false;
}
