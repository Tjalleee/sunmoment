import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;

import 'package:material_symbols_icons/symbols.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../background/widget_sync.dart';
import '../config.dart' show kSplashTheme, newLookEnabled, splashThemeEnabled;
import '../data/settings.dart';
import 'system_bars.dart';

/// How long a group (ExpansionTile) takes to open or close.
const kExpandDuration = SunMotion.medium;

/// And with which curve: a soft start and a soft end. Settings moves the
/// tapped heading with the same curve, so the two read as one motion
/// (internal notes).
const kExpandCurve = SunMotion.move;

/// The motion tokens of the app (animation pass 2026-11, implementer 1).
/// Calm and short: nothing moves longer than 300 ms (internal notes),
/// and nothing moves at all when the phone asks for less motion ([of]).
abstract final class SunMotion {
  /// Swaps and fades of small parts: a button, a dot, a card.
  static const short = Duration(milliseconds: 200);

  /// Scrolls, a group opening, a progress bar, a screen change.
  static const medium = Duration(milliseconds: 300);

  /// Things that appear: a quick start that settles softly.
  static const enter = Curves.easeOutCubic;

  /// Things that move or change size: a soft start and a soft end.
  static const move = Curves.easeInOutCubic;

  /// [d], or no time at all when the phone asks for less motion.
  static Duration of(BuildContext context, Duration d) =>
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
          ? Duration.zero
          : d;
}

/// Screen changes (animation pass 2026-11, implementer 1): the platform's
/// own transition (Android's predictive back, the iOS slide with its
/// swipe back), but at most [SunMotion.medium] long; Flutter's own are
/// 450 to 500 ms. With less motion asked, Flutter already shortens the
/// route's animation to a single frame (AnimationBehavior.normal).
class CalmPageTransitions extends PageTransitionsBuilder {
  final PageTransitionsBuilder inner;
  const CalmPageTransitions(this.inner);

  static Duration _cap(Duration d) =>
      d > SunMotion.medium ? SunMotion.medium : d;

  @override
  Duration get transitionDuration => _cap(inner.transitionDuration);

  @override
  Duration get reverseTransitionDuration =>
      _cap(inner.reverseTransitionDuration);

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      inner.delegatedTransition;

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
          Animation<double> animation, Animation<double> secondaryAnimation,
          Widget child) =>
      inner.buildTransitions(
          route, context, animation, secondaryAnimation, child);
}

/// The corner radii of the app, smallest to largest: [xs] small marks
/// (the chart's band), [s] chips, [m] tiles inside a card and text
/// fields, [l] cards and the day's card. Badges are stadium-shaped.
abstract final class SunRadii {
  static const xs = 8.0;
  static const s = 12.0;
  static const m = 16.0;
  static const l = 24.0;
}

/// The spacing scale of the app (update 1, E2, u1ruimte): every gap
/// (`SizedBox`) and every padding (`EdgeInsets`) in `lib/ui` is one of
/// these steps. Hairline nudges of 1 to 3 inside a chip or an icon
/// row, and 48 (two [xl]) for a large empty area, are the only
/// exceptions; test/update1_u1ruimte_test.dart guards it.
/// [xs] inside a line; [s] between a title and its text; [m] between
/// lines of a list; [l] the inside of a card and the screen's edge;
/// [xl] between questions and between sections; [xxl] a big break.
/// The widest a dialog gets (buildTheme's dialogTheme; dialogTitleWidth).
const kDialogMaxWidth = 560.0;

abstract final class SunSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Every allowed step, the exceptions included.
  static const allowed = [0.0, 1.0, 2.0, 3.0, xs, s, m, l, xl, xxl, 48.0];
}

/// Colours with a meaning in this app, tuned per brightness so text in
/// them stays readable. One meaning per colour:
/// - [sun]: the sun itself (bars, the chip of what to do now, dots);
/// - [sunText]: sun-coloured words and edges ("beste", window times);
/// - [mixed], [cloud]: a day with some sun, a grey day;
/// - [good]: done, healthy (check marks);
/// - [warn]: worth a look (a little low), never the sun's colour;
/// - [bad]: something is wrong (a true red);
/// - [cheap]: the cheap hours of the tariff (a twilight violet, never
///   the sun's colour: "sun or cheap hours" must tell apart);
/// - [sunEdge]: a darker rim on the sun bars, so they reach 3:1 on the
///   light paper (the amber itself is 2.0:1); null where the sun alone
///   is firm enough (dark).
/// Colours 2026-11 (internal notes, option A
/// "Zon op nachtblauw").
/// Primary blue is for buttons and links only, not for instructions.
@immutable
class SunColors extends ThemeExtension<SunColors> {
  /// Sunny: the best hours in the chart, the sunny-day icon.
  final Color sun;

  /// Sun-coloured text and lines ("Beste"), dark enough to read.
  final Color sunText;

  /// A day with some sun.
  final Color mixed;

  /// A grey day.
  final Color cloud;
  final Color good;
  final Color warn;
  final Color bad;

  /// The cheap hours of the tariff.
  final Color cheap;

  /// The rim of the sun bars; null: no rim.
  final Color? sunEdge;

  const SunColors({
    required this.sun,
    required this.sunText,
    required this.mixed,
    required this.cloud,
    required this.good,
    required this.warn,
    required this.bad,
    required this.cheap,
    this.sunEdge,
  });

  static const light = SunColors(
    sun: Color(0xFFF59E0B),
    // Review 6, §14.8 (R3-E): #B45309 just missed 4.5:1 on the sky and on
    // the "beste" tile. Colours 2026-11: the website's accent, 6.1:1 on
    // the paper, 5.3:1 on the sky's top.
    sunText: Color(0xFF9A4506),
    mixed: Color(0xFFB08000),
    cloud: Color(0xFF64748B),
    // 5.0:1 (was 4.7), and further from [bad] for deuteranopia: ΔE 35
    // between good and bad as a deuteranope sees them (Machado 2009,
    // severity 1, CIE76), more than the dark theme's 29.
    good: Color(0xFF0F7A4F),
    warn: Color(0xFF8F5F00),
    bad: Color(0xFFB42318),
    cheap: Color(0xFF5B3FC4),
    sunEdge: Color(0xFFC77700),
  );

  static const dark = SunColors(
    sun: Color(0xFFFBBF24),
    sunText: Color(0xFFFCD34D),
    mixed: Color(0xFFE8C468),
    cloud: Color(0xFF94A3B8),
    // Mint and a warmer red: good and bad apart for deuteranopia too
    // (ΔE 29, was 9).
    good: Color(0xFF6EE7B7),
    // Orange: distinct from the sun (#FBBF24) and from sunText.
    warn: Color(0xFFFB923C),
    bad: Color(0xFFFF6B6B),
    cheap: Color(0xFFB9A8FF),
  );

  static SunColors of(BuildContext context) =>
      Theme.of(context).extension<SunColors>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  SunColors copyWith({
    Color? sun,
    Color? sunText,
    Color? mixed,
    Color? cloud,
    Color? good,
    Color? warn,
    Color? bad,
    Color? cheap,
    Color? sunEdge,
  }) =>
      SunColors(
        sun: sun ?? this.sun,
        sunText: sunText ?? this.sunText,
        mixed: mixed ?? this.mixed,
        cloud: cloud ?? this.cloud,
        good: good ?? this.good,
        warn: warn ?? this.warn,
        bad: bad ?? this.bad,
        cheap: cheap ?? this.cheap,
        sunEdge: sunEdge ?? this.sunEdge,
      );

  @override
  SunColors lerp(SunColors? other, double t) {
    if (other == null) return this;
    return SunColors(
      sun: Color.lerp(sun, other.sun, t)!,
      sunText: Color.lerp(sunText, other.sunText, t)!,
      mixed: Color.lerp(mixed, other.mixed, t)!,
      cloud: Color.lerp(cloud, other.cloud, t)!,
      good: Color.lerp(good, other.good, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      bad: Color.lerp(bad, other.bad, t)!,
      cheap: Color.lerp(cheap, other.cheap, t)!,
      sunEdge: Color.lerp(sunEdge, other.sunEdge, t),
    );
  }
}

/// The app's base colour: everything else (buttons, chips, surfaces) is
/// derived from it with Material's tonal palettes.
class ZonPalette {
  final String name;
  final Color seed;
  final DynamicSchemeVariant variant;
  const ZonPalette(this.name, this.seed, this.variant);

  /// Sky blue: calm, and the sun stands out against it.
  static const sky = ZonPalette(
      'sky', Color(0xFF2E6E9E), DynamicSchemeVariant.tonalSpot);

  /// Warm, like the icon, with quieter surfaces than before.
  static const warm = ZonPalette(
      'warm', Color(0xFFE07A1F), DynamicSchemeVariant.tonalSpot);

  /// Fresh green, with the sun as accent.
  static const green = ZonPalette(
      'green', Color(0xFF2F7D5D), DynamicSchemeVariant.tonalSpot);
}

/// The palette the app uses.
const kPalette = ZonPalette.sky;

/// The sky of a day, behind the day's verdict on Today: clear blue into
/// warm morning light on a sunny day, quieter on a mixed one, a soft grey
/// on a grey one. Light and dark each keep the theme's own text colours
/// readable on every tone.
enum SkyMood { sunny, mixed, grey }

@immutable
class SkyTones {
  /// Top to bottom.
  final Color top;
  final Color bottom;

  /// The glow around the sun and the edge of the card.
  final Color glow;
  final Color edge;

  /// Clouds in the picture.
  final Color cloud;
  const SkyTones(
      {required this.top,
      required this.bottom,
      required this.glow,
      required this.edge,
      required this.cloud});

  static SkyTones of(SkyMood mood, Brightness b) => b == Brightness.dark
      ? switch (mood) {
          SkyMood.sunny => const SkyTones(
              top: Color(0xFF15273A),
              bottom: Color(0xFF33291A),
              glow: Color(0xFFFBBF24),
              edge: Color(0x33FBBF24),
              cloud: Color(0xFF8C9AAB)),
          SkyMood.mixed => const SkyTones(
              top: Color(0xFF18232F),
              bottom: Color(0xFF2A2720),
              glow: Color(0xFFE8C468),
              edge: Color(0x26E8C468),
              cloud: Color(0xFF8C9AAB)),
          SkyMood.grey => const SkyTones(
              top: Color(0xFF1A2027),
              bottom: Color(0xFF22272D),
              glow: Color(0xFF94A3B8),
              edge: Color(0x2694A3B8),
              cloud: Color(0xFF7D8A9A)),
        }
      : switch (mood) {
          SkyMood.sunny => const SkyTones(
              top: Color(0xFFD3EAFB),
              bottom: Color(0xFFFFEDC9),
              glow: Color(0xFFF59E0B),
              edge: Color(0x40F59E0B),
              cloud: Color(0xFFFFFFFF)),
          SkyMood.mixed => const SkyTones(
              top: Color(0xFFDCE7F0),
              bottom: Color(0xFFF7EDD6),
              glow: Color(0xFFE0A526),
              edge: Color(0x33B08000),
              cloud: Color(0xFFFFFFFF)),
          SkyMood.grey => const SkyTones(
              top: Color(0xFFE0E6EC),
              bottom: Color(0xFFEFF1F3),
              glow: Color(0xFF94A3B8),
              edge: Color(0x3364748B),
              cloud: Color(0xFFFFFFFF)),
        };

  LinearGradient get gradient => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [top, bottom]);
}

ThemeData buildTheme(Brightness brightness,
    {ZonPalette palette = kPalette, List<String>? fontFamilyFallback,
    String? fontFamily, bool highContrast = false, bool wideSpacing = false}) {
  final dark = brightness == Brightness.dark;
  final seeded = ColorScheme.fromSeed(
    seedColor: palette.seed,
    brightness: brightness,
    dynamicSchemeVariant: palette.variant,
  );
  // Light: warm paper instead of a cool blue-white, so the sky and the sun
  // in the day's card stand out; cards a step lighter than the page.
  // Dark: a neutral night, the cards a step lighter than the page.
  // Colours 2026-11: one paper and one night with the website, the
  // splash and the launch screen; tertiary is the cheap hours' colour.
  final plainScheme = dark
      ? seeded.copyWith(
          surface: const Color(0xFF10151B),
          surfaceContainerLowest: const Color(0xFF0B0F14),
          surfaceContainerLow: const Color(0xFF18202A),
          surfaceContainer: const Color(0xFF1E2833),
          outlineVariant: const Color(0xFF2C3744),
          tertiary: SunColors.dark.cheap,
        )
      : seeded.copyWith(
          // Cycle 3, group K (angle 101, glare on the balcony): the sky
          // palette's blue one tone deeper, so the main button ("Timer
          // gezet", white on blue) and the blue words reach 7:1 (WCAG
          // AAA) instead of 6.5 and 6.1. Same hue; the other palettes
          // are for comparison only and keep their own. Colours 2026-11:
          // the icon's own blue (BrandColors.field), white on it 8.3:1.
          primary: palette == ZonPalette.sky
              ? const Color(0xFF23507F)
              : seeded.primary,
          tertiary: SunColors.light.cheap,
          surface: const Color(0xFFFAF7F0),
          surfaceContainerLowest: const Color(0xFFFFFFFF),
          surfaceContainerLow: const Color(0xFFFFFFFF),
          surfaceContainer: const Color(0xFFF3F0EA),
          surfaceContainerHigh: const Color(0xFFEDEAE3),
          surfaceContainerHighest: const Color(0xFFE6E2DA),
          outlineVariant: const Color(0xFFE5DCCB),
        );
  // Group J (100): the phone asks for more contrast (iOS "Increase
  // Contrast", Android "High contrast text"): the muted grey text and the
  // lines as firm as the text itself (MaterialApp.highContrastTheme).
  final scheme = highContrast
      ? plainScheme.copyWith(
          onSurfaceVariant: plainScheme.onSurface,
          outline: plainScheme.onSurface,
          outlineVariant: plainScheme.outline,
        )
      : plainScheme;
  final shape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(SunRadii.l));
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    scaffoldBackgroundColor: scheme.surface,
    // Animation round (implementer 4): the plain ripple on every platform
    // (Android's sparkle spreads and fades for about 600 ms and is busier
    // than the rest of the app). main.dart turns it off when the phone
    // asks for no animations.
    splashFactory: InkRipple.splashFactory,
    extensions: [
      dark ? SunColors.dark : SunColors.light,
    ],
    // BACKLOG-UI (kNewLook, off for 1.0): the back and close buttons of
    // the app bars in the same family as every other icon (app_icon.dart).
    actionIconTheme: newLookEnabled ? _symbolActions : null,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      // Review 6, §1.30 (R6-D2): iOS centred a title with fewer than two
      // buttons beside it, so Today stood left and every other screen in
      // the middle. Everywhere at the start.
      centerTitle: false,
      // Android 15 edge to edge: the status bar's icons in the app's own
      // light or dark, not the phone's (ui/system_bars.dart).
      systemOverlayStyle: systemBarsStyle(brightness),
    ),
    // No margin: cards line up with the text around them; screens space
    // them themselves.
    // Refinement 2026-11 (internal notes):
    // in the light a whisper of lift, a soft warm shadow under the
    // hairline, so a white card rests on the paper instead of being
    // drawn on it. In the dark a shadow cannot be seen: the hairline
    // alone, as before.
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      elevation: dark ? 0 : kCardLift,
      shadowColor: dark ? null : kCardShadow,
      surfaceTintColor: Colors.transparent,
      color: scheme.surfaceContainerLow,
      shape: shape.copyWith(side: cardEdge(scheme)),
    ),
    // The choice must be plain at a glance (review of 28 October 2026): a
    // check mark and a firm fill, not only a pale tint.
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SunRadii.s)),
      // Owner's list 27 Nov, item 3: Flutter's check mark opened its own
      // space at the tap, so a chip grew and jumped to the next line. Each
      // chip now carries a [ChoiceMark] that always has its place.
      showCheckmark: false,
      // Review 6, §16.3 and §16.4 (R3-E): one look for "chosen", chips and
      // tiles alike: a soft fill, a firm 2 dp edge and a check mark (not a
      // full blue chip next to pale blue tiles). Dark: a deep blue, not
      // the bright light blue.
      selectedColor: chosenFill(scheme),
      // Refinement 2026-11: a chip that is not chosen on the cards' own
      // surface (as a choice tile, [BigChoice]), not on the paper behind.
      backgroundColor: scheme.surfaceContainerLow,
      checkmarkColor: chosenText(scheme),
      side: WidgetStateBorderSide.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? BorderSide(
                  color: states.contains(WidgetState.disabled)
                      ? scheme.outline
                      : scheme.primary,
                  width: 2)
              // Owner's list 27 Nov, item 3: the chip counts its edge in
              // its size, so the edge is 2 dp in both states (a softer
              // colour when not chosen): only the colour changes.
              : BorderSide(color: scheme.outlineVariant, width: 2)),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    // Animation pass 2026-11 (implementer 1): screen changes at most
    // 300 ms, the platform gestures kept (CalmPageTransitions).
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android:
          CalmPageTransitions(PredictiveBackPageTransitionsBuilder()),
      TargetPlatform.iOS:
          CalmPageTransitions(CupertinoPageTransitionsBuilder()),
      TargetPlatform.macOS:
          CalmPageTransitions(CupertinoPageTransitionsBuilder()),
      TargetPlatform.windows:
          CalmPageTransitions(ZoomPageTransitionsBuilder()),
      TargetPlatform.linux: CalmPageTransitions(ZoomPageTransitionsBuilder()),
      TargetPlatform.fuchsia:
          CalmPageTransitions(ZoomPageTransitionsBuilder()),
    }),
    // Owner, 23 Nov 2026: opening a Settings group felt like a jolt (the
    // default 200 ms ease-in ends at full speed). Every ExpansionTile now
    // opens and closes in 300 ms with a soft start and a soft end.
    // Lux round: no divider lines that fade in above and below an open
    // tile (the FAQ, the timer help); Settings already set this per tile.
    expansionTileTheme: const ExpansionTileThemeData(
      shape: Border(),
      collapsedShape: Border(),
      expansionAnimationStyle: AnimationStyle(
        duration: kExpandDuration,
        curve: kExpandCurve,
        reverseDuration: kExpandDuration,
        reverseCurve: kExpandCurve,
      ),
    ),
    // u2a11y (audit 100, dim 91): a dialog at most 560 dp wide (Material
    // 3), so its text keeps a reading width on a landscape tablet; it ran
    // 1200 dp wide at 200 % text.
    // Refinement 2026-11: a dialog and a bottom sheet with the cards'
    // corners (Material's own 28 stood next to cards of 24); in the light
    // on the cards' white instead of a grey beige, in the dark on the
    // night's own blue-grey a step above the cards, not a neutral grey.
    dialogTheme: DialogThemeData(
        constraints: const BoxConstraints(
            minWidth: 280, maxWidth: kDialogMaxWidth),
        shape: shape,
        backgroundColor: dark
            ? scheme.surfaceContainer
            : scheme.surfaceContainerLowest),
    bottomSheetTheme: BottomSheetThemeData(
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(SunRadii.l))),
      backgroundColor: dark ? null : scheme.surfaceContainerLowest,
      modalBackgroundColor: dark ? null : scheme.surfaceContainerLowest,
    ),
    // Every text field outlined; a long field keeps its label at the top.
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(SunRadii.m))),
      alignLabelWithHint: true,
      // The line under a field in full: what is wrong with a number was
      // cut off after one or three lines with large text on a small phone.
      helperMaxLines: 40,
      errorMaxLines: 20,
    ),
    // Review 6, §1.29 (R6-D2): a menu's field with the same corners as
    // every other text field (without this a DropdownMenu drew its own
    // 4 dp corners next to fields of 16 dp).
    dropdownMenuTheme: const DropdownMenuThemeData(
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(SunRadii.m))),
      ),
    ),
    // Batch UI (P012-1): a slider moves only when its thumb is dragged;
    // a stray tap on the track (a tremor, a scroll) no longer jumps the
    // value. The − and + beside it take the small steps.
    sliderTheme: const SliderThemeData(
        allowedInteraction: SliderInteraction.slideThumb),
    // Floating, rounded, clear of the screen's edges.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SunRadii.m)),
    ),
  );
  // One rhythm of type: headings a little firmer, numbers that line up.
  // Refinement 2026-11: figures of one width in every text style, so
  // times ("07:30", "13:40 – 15:10") and amounts ("€ 4,05") line up from
  // row to row and do not shift as a number changes. Roboto's figures
  // already are; the iPhone's own font draws them proportional otherwise.
  final t = _tabular(base.textTheme);
  // With sizes: the component themes below get no localized sizes of their
  // own (the text theme gets them when the theme is applied).
  final sized = base.typography.englishLike.merge(t);
  return base.copyWith(
    // Every screen's title the same: firm, in the text colour.
    appBarTheme: base.appBarTheme.copyWith(
      titleTextStyle: sized.titleLarge
          ?.copyWith(fontWeight: FontWeight.w600, color: scheme.onSurface),
    ),
    // The chosen chip's words in the colour that goes on its fill.
    chipTheme: base.chipTheme.copyWith(
      // A plain style with a state colour: the chip resolves only the
      // colour (a state text style would lose the font).
      labelStyle: sized.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? chosenText(scheme)
                  : scheme.onSurface)),
    ),
    // List rows (settings, help) a touch firmer than body text.
    listTileTheme: ListTileThemeData(
      titleTextStyle:
          sized.titleMedium?.copyWith(fontWeight: FontWeight.w500),
    ),
    // The one main action of a screen: easy to hit, a firm label.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        // Review 6, §16.4 (R3-E): in the dark the main button was a bright
        // light blue (#9ACBFA, 10.8:1 on the page): the seed blue with
        // white words instead (5.47:1). Links stay light blue.
        backgroundColor: dark ? kDarkButton : null,
        foregroundColor: dark ? Colors.white : null,
        textStyle: sized.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    // Review 6, §14.4 (R3-E): an outlined button as high as a filled one,
    // and with room to grow with large text (8 dp above and below).
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      ),
    ),
    // Today and tomorrow: a calm pill, the chosen day a warm sun tint
    // (not a saturated blue: blue is for buttons).
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: WidgetStatePropertyAll(
            t.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
        // Batch UI (P011-4): the chosen part with a firm edge (the tint
        // alone was about 1.2:1 against the others), the rest with a
        // clear one; as the Today/Tomorrow tabs.
        side: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? BorderSide(
                    color: (dark ? SunColors.dark : SunColors.light).sunText,
                    width: 2)
                : BorderSide(color: scheme.outline)),
        foregroundColor: WidgetStatePropertyAll(scheme.onSurface),
        backgroundColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? Color.alphaBlend(
                    (dark ? SunColors.dark : SunColors.light)
                        .sun
                        .withValues(alpha: dark ? 0.22 : 0.26),
                    scheme.surfaceContainerLowest)
                : scheme.surfaceContainerLow),
      ),
    ),
    // kWideTextSpacing: the spacing of WCAG 1.4.12 over every style.
    textTheme: _maybeWide(wideSpacing, base.typography.englishLike, t.copyWith(
      // Review 6, §14.2 (R3-E): a whole sentence that explains or warns is
      // never 12 points: the small body style is 14, in the normal text
      // colour unless a screen dims it. 12 points stays for the label
      // styles (source and licence lines).
      bodySmall: t.bodySmall?.copyWith(
          fontSize: 14, height: 20 / 14, letterSpacing: 0.25),
      displaySmall: t.displaySmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          fontFeatures: const [FontFeature.tabularFigures()]),
      headlineMedium:
          t.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
      headlineSmall: t.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
      titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    )),
  );
}

TextTheme _maybeWide(bool wide, TextTheme sizes, TextTheme t) =>
    wide ? _wide(t, sizes) : t;

/// Refinement 2026-11: how high a card rests on the light paper (dp of
/// Material elevation) and the warm umber of its shadow, faint enough
/// that only the lower edge softens. Not in the dark ([buildTheme]).
const kCardLift = 1.0;
const kCardShadow = Color(0x26664A1E);

/// The hairline around every card (Card, the Settings groups): the
/// theme's quiet edge, a little lighter in the light, where the soft
/// shadow now carries part of the edge.
BorderSide cardEdge(ColorScheme scheme) => BorderSide(
    color: scheme.outlineVariant
        .withValues(alpha: scheme.brightness == Brightness.dark ? 0.7 : 0.75));

/// [theme] with tabular figures in each of its styles ([buildTheme]).
TextTheme _tabular(TextTheme theme) {
  const tnum = [FontFeature.tabularFigures()];
  TextStyle? f(TextStyle? s) => s?.copyWith(fontFeatures: tnum);
  return theme.copyWith(
    displayLarge: f(theme.displayLarge),
    displayMedium: f(theme.displayMedium),
    displaySmall: f(theme.displaySmall),
    headlineLarge: f(theme.headlineLarge),
    headlineMedium: f(theme.headlineMedium),
    headlineSmall: f(theme.headlineSmall),
    titleLarge: f(theme.titleLarge),
    titleMedium: f(theme.titleMedium),
    titleSmall: f(theme.titleSmall),
    bodyLarge: f(theme.bodyLarge),
    bodyMedium: f(theme.bodyMedium),
    bodySmall: f(theme.bodySmall),
    labelLarge: f(theme.labelLarge),
    labelMedium: f(theme.labelMedium),
    labelSmall: f(theme.labelSmall),
  );
}

/// Review 6, §16.4 (R3-E): the main button's fill in the dark.
const kDarkButton = Color(0xFF2E6E9E);

/// Review 6, §16.3 (R3-E): the fill and the words of what is chosen (a
/// chip, a choice tile); with it goes a 2 dp edge in `primary` and a
/// check mark or a filled radio mark.
Color chosenFill(ColorScheme scheme) => scheme.brightness == Brightness.dark
    ? const Color(0xFF24506F)
    : scheme.primaryContainer;
Color chosenText(ColorScheme scheme) => scheme.brightness == Brightness.dark
    ? const Color(0xFFD6E9FB)
    : scheme.onPrimaryContainer;

/// Light, dark, or as the phone is set (the default).
final appTheme = ValueNotifier<AppTheme>(AppTheme.system);

/// Applies [theme] to the app and to the home-screen widget.
void useTheme(AppTheme theme) {
  appTheme.value = theme;
  saveWidgetTheme(theme.name).catchError((_) {});
  saveSplashTheme(theme).catchError((_) {});
}

/// The stored key the Android side reads for the splash's theme.
const splashThemeKey = 'zn_splash_theme';

/// Cycle 3, group K (angle 106): the theme for the Android splash
/// ([kSplashTheme]; AppNightMode.kt reads it). Without the flag the key
/// is gone and the splash follows the phone, as before.
Future<void> saveSplashTheme(AppTheme theme) async {
  final prefs = await SharedPreferences.getInstance();
  if (!splashThemeEnabled) {
    if (prefs.containsKey(splashThemeKey)) await prefs.remove(splashThemeKey);
    return;
  }
  if (prefs.getString(splashThemeKey) == theme.name) return;
  await prefs.setString(splashThemeKey, theme.name);
}

ThemeMode themeModeOf(AppTheme t) => switch (t) {
      AppTheme.system => ThemeMode.system,
      AppTheme.light => ThemeMode.light,
      AppTheme.dark => ThemeMode.dark,
    };

/// Review 15 A8: "monospace" exists on Android only; iOS falls back to its
/// own fixed-width faces instead of the proportional system font.
const monospaceFallback = ['Menlo', 'Courier', 'monospace'];

/// BACKLOG-UI (kNewLook): the app bar's back and close icons from
/// Material Symbols, as Flutter draws them (an iOS arrow on Apple).
final _symbolActions = ActionIconThemeData(
  backButtonIconBuilder: (context) => Icon(
      switch (Theme.of(context).platform) {
        TargetPlatform.iOS || TargetPlatform.macOS => Symbols.arrow_back_ios_new,
        _ => Symbols.arrow_back,
      }),
  closeButtonIconBuilder: (context) => const Icon(Symbols.close),
);

/// Update 2 (u2settings, D88): the style of a FilledButton.tonal (a second
/// action). The theme's dark main-button colour ([kDarkButton], white
/// words) reached tonal buttons too, as Flutter has no theme of their
/// own: in the dark they were as loud as the screen's one main action.
/// There they keep the quiet secondary container, as in the light.
ButtonStyle? tonalButtonStyle(BuildContext context) {
  final theme = Theme.of(context);
  if (theme.brightness != Brightness.dark) return null;
  final scheme = theme.colorScheme;
  return FilledButton.styleFrom(
      backgroundColor: scheme.secondaryContainer,
      foregroundColor: scheme.onSecondaryContainer);
}

/// Alignment round (30 Nov 2026, internal notes): a text button under
/// or between lines of body text starts at that text's edge: its label
/// (or its icon) stands flush with the line above, not 12 dp in. The
/// touch area stays at least 48 × 48 dp; 12 dp at the end and 8 above
/// and below (a label of two lines) keep the ripple around the label.
/// Directional, so it mirrors in right to left. [style] (a colour, a
/// larger minimum) wins where it says something.
ButtonStyle startEdgeLink([ButtonStyle? style]) =>
    (style ?? const ButtonStyle()).merge(TextButton.styleFrom(
        padding: const EdgeInsetsDirectional.fromSTEB(0, 8, 12, 8),
        minimumSize: const Size(48, 48)));

/// [t] with the text spacing of WCAG 1.4.12: letters 0.12 em apart, lines
/// at least 1.5 times the size ([kWideTextSpacing]). [sizes] gives the
/// size and height where [t] leaves them to the localized typography.
TextTheme _wide(TextTheme t, TextTheme sizes) {
  TextStyle? w(TextStyle? s, TextStyle? ref) {
    final size = s?.fontSize ?? ref?.fontSize;
    if (s == null || size == null) return s;
    final h = s.height ?? ref?.height;
    return s.copyWith(
        letterSpacing: 0.12 * size,
        height: h == null || h < 1.5 ? 1.5 : h);
  }
  return t.copyWith(
      displayLarge: w(t.displayLarge, sizes.displayLarge),
      displayMedium: w(t.displayMedium, sizes.displayMedium),
      displaySmall: w(t.displaySmall, sizes.displaySmall),
      headlineLarge: w(t.headlineLarge, sizes.headlineLarge),
      headlineMedium: w(t.headlineMedium, sizes.headlineMedium),
      headlineSmall: w(t.headlineSmall, sizes.headlineSmall),
      titleLarge: w(t.titleLarge, sizes.titleLarge),
      titleMedium: w(t.titleMedium, sizes.titleMedium),
      titleSmall: w(t.titleSmall, sizes.titleSmall),
      bodyLarge: w(t.bodyLarge, sizes.bodyLarge),
      bodyMedium: w(t.bodyMedium, sizes.bodyMedium),
      bodySmall: w(t.bodySmall, sizes.bodySmall),
      labelLarge: w(t.labelLarge, sizes.labelLarge),
      labelMedium: w(t.labelMedium, sizes.labelMedium),
      labelSmall: w(t.labelSmall, sizes.labelSmall));
}

/// Fixer 56: [child] changes height smoothly ([kExpandDuration]); with
/// less motion it is just [child] (an AnimatedSize with a zero duration
/// tripped a layout assert in the household screen tests). Shared since
/// the lux round: the household screen's blocks grow with it too.
Widget growSmooth(BuildContext context, Widget child) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? child
        : AnimatedSize(
            duration: kExpandDuration,
            curve: kExpandCurve,
            alignment: Alignment.topCenter,
            child: child);
