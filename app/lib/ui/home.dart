import 'dart:async';

import 'package:flutter/material.dart';

import '../background/notifications.dart' show Notifications;
import '../background/scheduler.dart';
import '../background/widget_sync.dart' show dropWidgetPlan;
import '../billing/shop.dart';
import '../data/migrations.dart';
import '../data/settings.dart';
import '../data/whats_new.dart';
import '../feedback/error_log.dart';
import '../l10n/strings.dart';
import 'onboarding.dart';
import 'settings_unreadable.dart';
import 'theme.dart';
import 'today.dart';

/// Entry point decides between onboarding and the today screen.
class SunMomentHome extends StatefulWidget {
  /// Read by main() before the first frame ([settingsLoaded]); otherwise
  /// this screen reads them itself.
  final Settings? settings;
  final bool settingsLoaded;

  /// The notifications and background tasks starting up (main.dart): the
  /// startup pipeline waits for them.
  final Future<void>? services;
  const SunMomentHome(
      {super.key, this.settings, this.settingsLoaded = false, this.services});
  @override
  State<SunMomentHome> createState() => _SunMomentHomeState();
}

class _SunMomentHomeState extends State<SunMomentHome> {
  Settings? _settings;
  bool _loaded = false;

  /// Review 9 #8 (R9B): a refund while Today is open: Today starts anew,
  /// reads the access and says it once ([Access.noteRefund]).
  StreamSubscription<ShopEvent>? _shopSub;
  int _refunds = 0;

  @override
  void dispose() {
    _shopSub?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _shopSub = shop.changes.listen((e) {
      // Update 2 (u2money, D36): a purchase (or the App Store trial) found
      // at start-up too: on a locked grey day no PaywallCard is there to
      // hear it, so Today starts anew and reads the access.
      if ((e == ShopEvent.refunded ||
              e == ShopEvent.bought ||
              e == ShopEvent.trialStarted) &&
          mounted) {
        setState(() => _refunds++);
      }
    });
    if (widget.settingsLoaded) {
      // No spinner frame: the screen itself at once (main() already set
      // the language and the look).
      _settings = widget.settings;
      _loaded = true;
      unawaited(_startPipeline(_settings));
      return;
    }
    Settings.load().then(_show, onError: (Object e) {
      // Settings that cannot be read at all: the introduction, as for a
      // first start (Settings.load already kept a copy of broken ones).
      unawaited(logError('home.load', e));
      return _show(null);
    });
  }

  void _useLook(Settings? s) {
    // GROUP-AA (angle 266): the first of the phone's languages we have.
    useLanguage(s?.language ??
        deviceLanguage(WidgetsBinding.instance.platformDispatcher));
    useTheme(s?.appTheme ?? AppTheme.system);
  }

  Future<void> _show(Settings? s) async {
    // update 4 (u4infra, a50 #43): stored but unreadable settings get
    // their own screen first ([SettingsUnreadableScreen]).
    // P068-1: settings that read again (a retry, a backup put back) end
    // the unreadable state, also for the automatic backup.
    settingsUnreadable = s == null && await storedSettingsUnreadable();
    // P068-3 (open findings, 30 Nov 2026): the messages set ahead (up to
    // a week) were planned with settings that can no longer be read; they
    // stop until the settings read again or a new start.
    if (settingsUnreadable) {
      unawaited(Notifications.cancelAllMessages()
          .catchError((Object e) => logError('settings.unreadable', e)));
      unawaited(dropWidgetPlan()
          .catchError((Object e) => logError('settings.unreadable', e)));
    }
    if (!mounted) return;
    _useLook(s);
    setState(() {
      _settings = s;
      _loaded = true;
    });
    await _startPipeline(s);
  }

  /// Self-healing: an app start re-plans the background fetch and the
  /// morning notification (productplan §9). Not when it ran through less
  /// than an hour ago for the same settings, app version and day
  /// ([pipelineRanRecently]); Today fetches its own forecast anyway.
  Future<void> _startPipeline(Settings? s) async {
    if (s == null) return;
    try {
      await widget.services;
    } catch (e) {
      await logError('fg.pipeline', e);
    }
    // The same step as when the app comes back to the front (Today).
    await replanFromApp(s);
  }

  @override
  Widget build(BuildContext context) {
    // Animation pass: the screens follow each other with a short fade
    // (220 ms, like Today's skeleton; instant with less motion) instead
    // of a hard cut. Only the new screen is laid out.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: still ? Duration.zero : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      layoutBuilder: (current, previous) =>
          current ?? const SizedBox.shrink(),
      transitionBuilder: (child, a) => FadeTransition(opacity: a, child: child),
      child: _screen(),
    );
  }

  Widget _screen() {
    if (!_loaded) {
      // Animation pass: a calm empty screen for the moment the settings
      // load, not a spinner right before Today's own skeleton.
      return const Scaffold(key: ValueKey('laden'));
    }
    final s = _settings;
    if (s == null && settingsUnreadable) {
      return SettingsUnreadableScreen(
          key: const ValueKey('onleesbaar'),
          onRetry: () async {
            Settings? again;
            try {
              again = await Settings.load();
            } catch (e) {
              await logError('home.load', e);
            }
            // a25fix7 (settings-2): main() skipped the one-time steps while
            // the settings could not be read; they run now that they can.
            if (again != null) await runAppMigrations(again);
            await _show(again);
          },
          onStartOver: () => setState(() => settingsUnreadable = false));
    }
    if (s == null) {
      return OnboardingScreen(key: const ValueKey('intro'), onFinished: (ns) {
        // A new installation: everything is new, no "Wat is er nieuw".
        unawaited(markWhatsNewSeen());
        setState(() {
          _settings = ns;
        });
      });
    }
    return TodayScreen(
        key: ValueKey('vandaag_$_refunds'), settings: s, autoTomorrow: true);
  }
}
