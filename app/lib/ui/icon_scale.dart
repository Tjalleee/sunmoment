import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Icons grow with large text (UX review 3, idea 9): at 200% text the
// gear, share, (i) and "?" stayed at their Material size next to words
// twice as big. They grow as the text does, but at most 1.5×, so a row of
// icons still fits.

/// How much icons grow with the phone's text size: as the text, between
/// 1× and 1.5×.
double iconScaleOf(BuildContext context) =>
    (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1.0, 1.5);

/// An icon of [size] that grows with the text ([iconScaleOf]); for icons
/// with a size of their own.
double scaledIconSize(BuildContext context, double size) =>
    size * iconScaleOf(context);

/// Between the app and its screens (MaterialApp.builder): the icons
/// without a size of their own (icon buttons, the app bar) grow with the
/// text. Nothing changes at the normal text size.
class TextScaledIcons extends StatelessWidget {
  final Widget child;
  const TextScaledIcons({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final f = iconScaleOf(context);
    if (f == 1.0) return child;
    final t = Theme.of(context);
    final size = 24 * f;
    IconThemeData grow(IconThemeData? d, Color color) =>
        (d ?? IconThemeData(color: color)).copyWith(size: size);
    // P015-3 (open findings, 30 Nov 2026): the icon in a button
    // (TextButton.icon and the like) takes its size from the button's
    // style, not from the icon theme: 18 dp grown the same way, the
    // rest of each button's style kept.
    ButtonStyle button(ButtonStyle? st) => (st ?? const ButtonStyle())
        .copyWith(iconSize: WidgetStatePropertyAll(18 * f));
    return Theme(
      data: t.copyWith(
        iconTheme: grow(t.iconTheme, t.colorScheme.onSurface),
        textButtonTheme:
            TextButtonThemeData(style: button(t.textButtonTheme.style)),
        outlinedButtonTheme:
            OutlinedButtonThemeData(style: button(t.outlinedButtonTheme.style)),
        filledButtonTheme:
            FilledButtonThemeData(style: button(t.filledButtonTheme.style)),
        elevatedButtonTheme: ElevatedButtonThemeData(
            style: button(t.elevatedButtonTheme.style)),
        appBarTheme: t.appBarTheme.copyWith(
          // Core batch (P015-1): room for a title on two lines
          // ([appBarTitle]); 84 dp at 150 % text and more.
          toolbarHeight: kToolbarHeight * f,
          iconTheme: grow(t.appBarTheme.iconTheme, t.colorScheme.onSurface),
          actionsIconTheme: grow(t.appBarTheme.actionsIconTheme,
              t.colorScheme.onSurfaceVariant),
        ),
      ),
      child: child,
    );
  }
}

/// A menu's width of [base] at the normal text size, grown with the
/// text (at 200% "07:00" and "Schatten bis etwa" were cut off in a fixed
/// 150 or 200), but never wider than the screen less the settings'
/// margins.
double scaledMenuWidth(BuildContext context, double base) {
  final grown = MediaQuery.textScalerOf(context).scale(base);
  final room = MediaQuery.sizeOf(context).width - 64;
  return room < base ? (room > 0 ? room : base) : (grown < room ? grown : room);
}

/// A menu's height of [base] at the normal text size, grown with the
/// text like [scaledMenuWidth], but never more than 60% of the screen's
/// height (so the menu still fits above or below its field).
double scaledMenuHeight(BuildContext context, [double base = 300]) {
  final grown = MediaQuery.textScalerOf(context).scale(base);
  final room = MediaQuery.sizeOf(context).height * 0.6;
  if (room <= base) return room;
  return grown <= base ? base : (grown < room ? grown : room);
}

/// The share icon of the platform (review 6, §1.31, R6-D2): the iOS shape
/// on iPhone, iPad and Mac, the Android shape everywhere else. One helper,
/// so no screen picks its own.
IconData get shareIcon => switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => Icons.ios_share,
      _ => Icons.share_outlined,
    };

/// Review 6, §14.3 (R3-E): a check box, switch or radio mark stayed a dot
/// next to words twice as big. It grows with the text, at most 1.3×; the
/// touch area was large enough already.
class ScaledControl extends StatelessWidget {
  final Widget child;
  const ScaledControl({super.key, required this.child});

  static double scaleOf(BuildContext context) =>
      iconScaleOf(context).clamp(1.0, 1.3);

  @override
  Widget build(BuildContext context) {
    final f = scaleOf(context);
    return f == 1.0 ? child : Transform.scale(scale: f, child: child);
  }
}

/// A row with a switch, as `SwitchListTile`, with two differences (review
/// 6, R3-E): §17.2 the switch is the platform's own (the iOS switch on an
/// iPhone), and §14.3 it grows with large text ([ScaledControl]).
class SunSwitchTile extends StatelessWidget {
  final Widget? title;
  final Widget? subtitle;
  final Widget? secondary;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final EdgeInsetsGeometry? contentPadding;
  final bool? dense;
  final bool isThreeLine;
  const SunSwitchTile({
    super.key,
    this.title,
    this.subtitle,
    this.secondary,
    required this.value,
    required this.onChanged,
    this.contentPadding,
    this.dense,
    this.isThreeLine = false,
  });

  @override
  Widget build(BuildContext context) {
    final f = ScaledControl.scaleOf(context);
    return MergeSemantics(
      child: ListTile(
        title: title,
        subtitle: subtitle,
        leading: secondary,
        contentPadding: contentPadding,
        dense: dense,
        isThreeLine: isThreeLine,
        enabled: onChanged != null,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        trailing: Padding(
          // Room for the grown switch, so it stays inside the row.
          padding: EdgeInsetsDirectional.only(start: (f - 1) * 26),
          child: ScaledControl(
            child: ExcludeFocus(
              child: Switch.adaptive(value: value, onChanged: onChanged),
            ),
          ),
        ),
      ),
    );
  }
}
