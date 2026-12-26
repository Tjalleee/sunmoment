/// P047-2 (honderd perspectieven, 2026-11): the home-screen widget stays
/// findable after its card on Today is gone ("Niet meer tonen"): one row
/// in Settings, "Taal en weergave". Only where the widget can still be
/// added (not placed yet); nothing at all elsewhere, not even a gap.
library;

import 'package:flutter/material.dart';

import '../../background/widget_sync.dart';
import '../../l10n/strings.dart';
import '../announce.dart' show keepBarOf;
import '../app_icon.dart';
import '../whole_words.dart';
import 'settings_group.dart';

class WidgetPinRow extends StatefulWidget {
  const WidgetPinRow({super.key, this.openFull});

  /// Group BR: the full version is closed. The row then says that the
  /// widget belongs to it and leads there; before, it put a widget on the
  /// home screen that only said the trial was over.
  final VoidCallback? openFull;

  @override
  State<WidgetPinRow> createState() => _WidgetPinRowState();
}

class _WidgetPinRowState extends State<WidgetPinRow> {
  WidgetPinStatus? _status;

  /// X2 (ronde 5): back from the launcher's dialog or the Home Screen
  /// (the widget placed by hand there), the status is read again, so the
  /// row goes once the widget is placed instead of staying until Settings
  /// is opened anew.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final status = await widgetPinStatus();
    if (mounted) setState(() => _status = status);
  }

  Future<void> _add() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (_status == WidgetPinStatus.manual) {
      // iOS: only the user can put it there; say how.
      if (messenger != null) {
        showSettingsMessage(messenger, _steps(messenger, S.widgetPinUitlegIos));
      }
      return;
    }
    // As the card on Today: the launcher's own dialog, or how by hand.
    if (!await requestPinWidget()) {
      if (messenger != null) {
        showSettingsMessage(messenger, _steps(messenger, S.widgetHandmatig));
      }
    }
  }

  /// lux-4: steps to follow by hand stay ten seconds, as the same text
  /// does on Today (it went after the default four).
  static SnackBar _steps(ScaffoldMessengerState messenger, String text) =>
      SnackBar(
        persist: keepBarOf(messenger),
        duration: const Duration(seconds: 10),
        content: Text(text),
      );

  @override
  Widget build(BuildContext context) {
    final status = _status;
    if (status != WidgetPinStatus.available &&
        status != WidgetPinStatus.manual) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        settingsGap,
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Icons.widgets_outlined),
          title: WholeWordsText(S.widgetPinTitel),
          subtitle: widget.openFull == null
              ? null
              : WholeWordsText(S.widgetVolledig,
                  key: const ValueKey('widget_volledig')),
          trailing: AppIcon(widget.openFull == null
              ? Icons.chevron_right
              : Icons.lock_outline),
          onTap: widget.openFull ?? _add,
        ),
      ],
    );
  }
}
