import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../feedback/system.dart';
import '../l10n/strings.dart';
import 'announce.dart';

/// Opens [url] in the browser (review 21, 21.5.1). When it does not
/// open, the address goes to the clipboard and a short message says so,
/// so a source can still be checked.
///
/// Only a web page (https) is handed to the system; anything else is
/// copied instead. The native side refuses it too; here it is tested.
///
/// [open] false: never opened, only copied. For an address from a
/// server's answer that is not on that service's own domain (Home
/// Connect's login page).
Future<void> openOrCopy(BuildContext context, String url,
    {bool open = true}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (open && isWebLink(url) && await openLinkForTest(url)) return;
  await Clipboard.setData(ClipboardData(text: url));
  // Group J (v2): said on an iPhone too: VoiceOver does not read the bar
  // by itself, and the link "did nothing" ([showSaidBar]).
  if (messenger != null) showSaidBar(messenger, S.linkNietOpen);
}

/// How [openOrCopy] opens a link; a test swaps it.
@visibleForTesting
Future<bool> Function(String url) openLinkForTest = SystemChannel.openUrl;

/// Whether [url] is a web page the browser may open: https, with a host,
/// and no user name or password in it.
bool isWebLink(String url) {
  final u = Uri.tryParse(url);
  return u != null &&
      u.scheme == 'https' &&
      url.startsWith('https://') &&
      u.host.isNotEmpty &&
      u.userInfo.isEmpty;
}
