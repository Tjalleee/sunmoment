import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../feedback/system.dart';
import '../l10n/strings.dart';
import 'announce.dart';

/// Opens [url] in the browser (review 21, 21.5.1). When it does not
/// open, the address goes to the clipboard and a short message says so,
/// so a source can still be checked.
Future<void> openOrCopy(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (await openLinkForTest(url)) return;
  await Clipboard.setData(ClipboardData(text: url));
  // Group J (v2): said on an iPhone too: VoiceOver does not read the bar
  // by itself, and the link "did nothing" ([showSaidBar]).
  if (messenger != null) showSaidBar(messenger, S.linkNietOpen);
}

/// How [openOrCopy] opens a link; a test swaps it.
@visibleForTesting
Future<bool> Function(String url) openLinkForTest = SystemChannel.openUrl;
