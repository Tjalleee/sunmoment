import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../config.dart';
import '../core/sun_week.dart' show SunMonth;
import '../feedback/system.dart';
import '../l10n/strings.dart';
import 'icon_scale.dart';
import 'sky_art.dart';
import 'theme.dart';
import 'app_icon.dart';
import 'modal_motion.dart';
import 'announce.dart';

// "Oktober op eigen zon" as a picture to share (brainstorm-2-2026-11.md
// §4.10): only on a tap, never a pop-up. What it shows is what the month
// card says: the runs on the own sun and the kWh those runs used
// ([Strings.maandKwh], since SLOT-LOGICA-2; not the roof's yield). No
// money (it differs per country and tariff), no name, no place. Under it
// where to find the app: Google Play on Android, the App Store on iPhone
// (no other store named there).

/// The store line on the picture: the App Store on iPhone and iPad,
/// Google Play elsewhere.
String storeLine(TargetPlatform platform) =>
    platform == TargetPlatform.iOS ? S.deelInAppStore : S.deelOpPlay;

/// The text that goes with the picture: the month's title, the runs and
/// the kWh as the picture says them (so the month still arrives when only
/// the text does), and on Android the Play link (the store page of this
/// app, as Settings opens it). On iPhone no link: the App Store page has
/// no address until the app is in App Store Connect (internal notes).
String monthShareText(SunMonth month, TargetPlatform platform,
        {bool balkon = false}) =>
    [
      S.maandTitel(month.month),
      S.maandBeurten(month.runs, month.days, samen: month.together),
      if (month.wholeKwh case final kwh?) S.maandKwh(kwh, balkon: balkon),
      storeLine(platform),
      if (platform != TargetPlatform.iOS) playStoreUrl,
    ].join('\n');

/// The picture itself: the sky of a sunny day, the month, its runs and
/// kWh, and the store line. Always light, so it looks the same wherever
/// it is shown.
class MonthShareCard extends StatelessWidget {
  final SunMonth month;
  final TargetPlatform platform;

  /// Only a balcony kit (Group C, angle 30): "van je balkonset".
  final bool balkon;
  const MonthShareCard(
      {super.key,
      required this.month,
      required this.platform,
      this.balkon = false});

  /// The picture's size in logical pixels (square, as most chats show it).
  static const side = 320.0;

  @override
  Widget build(BuildContext context) {
    final tones = SkyTones.of(SkyMood.sunny, Brightness.light);
    // Light, with the app's own fonts (and their fallbacks for other
    // scripts).
    final font = Theme.of(context).textTheme.bodyMedium;
    final theme = buildTheme(Brightness.light,
        fontFamily: font?.fontFamily,
        fontFamilyFallback: font?.fontFamilyFallback);
    // Colours 2026-11: the same ink as the website and the store.
    const ink = Color(0xFF142231);
    const soft = Color(0xFF465466);
    final kwh = month.wholeKwh;
    // The picture keeps its own size and text size: it is an image, not a
    // screen (the phone's large text would not fit the square).
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Theme(
        data: theme,
        // The text styles with their sizes, as the theme applies them.
        child: Builder(builder: (context) {
          final text = Theme.of(context).textTheme;
          return Container(
          width: side,
          height: side,
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tones.top, tones.bottom],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkyArt(mood: SkyMood.sunny, size: 72),
              const Spacer(),
              Text(S.maandTitel(month.month),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineSmall
                      ?.copyWith(color: ink, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(S.maandBeurten(month.runs, month.days, samen: month.together),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(color: ink)),
              if (kwh != null) ...[
                const SizedBox(height: 4),
                Text(S.maandKwh(kwh, balkon: balkon),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(color: soft)),
              ],
              const Spacer(),
              Text(storeLine(platform),
                  key: const ValueKey('deel_winkel'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge
                      ?.copyWith(color: soft, fontWeight: FontWeight.w600)),
            ],
          ),
        );
        }),
      ),
    );
  }
}

/// Shows the picture first (what is shared, without name or place), then
/// shares it as a PNG with [monthShareText]. Without a share sheet (tests,
/// an app without the channel) the text alone, through the plain share.
Future<void> shareMonth(BuildContext context, SunMonth month,
    {bool balkon = false}) async {
  // 25.3.1: a double tap on "Deel maand" opened two dialogs.
  if (_monthShareOpen) return;
  final platform = defaultTargetPlatform;
  final boundary = GlobalKey();
  // u2widget (D69): the share runs once. A second tap while the picture
  // was made (toImage and the PNG take real time on a phone) passed
  // context.mounted (the dialog is still mounted while it closes) and its
  // Navigator.pop took the screen under the dialog away (Today: a black
  // screen), with two share sheets.
  var sending = false;
  // Captured before the dialog closes: "Gekopieerd" when no share sheet
  // could be shown, as "Deel met huisgenoot" does.
  final messenger = ScaffoldMessenger.maybeOf(context);
  _monthShareOpen = true;
  try {
  await showDialog<void>(
    context: context,
    animationStyle: stillDialogStyle(context),
    builder: (context) {
      // P015-6 (open findings, 30 Nov 2026): the picture is shrunk into
      // the dialog (its words about 11 px); with any larger text (was: above 1.3) its lines
      // stand under it once more at the user's size, and a screen reader
      // reads them there only.
      final large = MediaQuery.textScalerOf(context).scale(1) > 1.0;
      final kwh = month.wholeKwh;
      final picture = FittedBox(
        child: RepaintBoundary(
          key: boundary,
          child: MonthShareCard(
              month: month, platform: platform, balkon: balkon),
        ),
      );
      return AlertDialog(
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (large) ExcludeSemantics(child: picture) else picture,
          if (large) ...[
            const SizedBox(height: 12),
            Text(S.maandTitel(month.month),
                key: const ValueKey('maand_delen_groot'),
                style: Theme.of(context).textTheme.titleMedium),
            Text(S.maandBeurten(month.runs, month.days,
                samen: month.together)),
            if (kwh != null) Text(S.maandKwh(kwh, balkon: balkon)),
          ],
          const SizedBox(height: 12),
          Text(S.deelPlaatjeUitleg),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(S.annuleren)),
        FilledButton.icon(
            key: const ValueKey('maand_delen_ok'),
            icon: AppIcon(shareIcon),
            onPressed: () async {
              if (sending) return;
              sending = true;
              final png = await _png(boundary);
              if (!context.mounted) return;
              // Only this dialog, never the route under it.
              if (ModalRoute.of(context)?.isCurrent ?? false) {
                Navigator.pop(context);
              }
              final text = monthShareText(month, platform, balkon: balkon);
              final shared = png != null &&
                  await SystemChannel.shareImage(
                      png: png, subject: S.maandTitel(month.month), text: text);
              if (!shared &&
                  !await SystemChannel.share(
                      subject: S.maandTitel(month.month), text: text)) {
                // u2widget (low, dim 94): no share sheet at all: the text
                // on the clipboard, and say so.
                await Clipboard.setData(ClipboardData(text: text));
                // Group J (v2): said on an iPhone too ([showSaidBar]).
                if (messenger != null) {
                  showSaidBar(messenger, S.feedbackGekopieerd);
                }
              }
            },
            label: Text(S.snelDelenKort)),
      ],
    );
    },
  );
  } finally {
    _monthShareOpen = false;
  }
}

/// Whether a month dialog is open (25.3.1).
bool _monthShareOpen = false;

/// The picture at three times its size (sharp on any phone), or null.
Future<Uint8List?> _png(GlobalKey key) async {
  try {
    final r = key.currentContext?.findRenderObject();
    if (r is! RenderRepaintBoundary) return null;
    final image = await r.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}
