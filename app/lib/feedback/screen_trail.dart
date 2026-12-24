import 'package:flutter/material.dart';

/// The last screens the user opened (their widget names, "SettingsScreen",
/// "WhySheet"), newest last, for "Deze zin klopt niet" in the feedback:
/// which screen the sentence was on (brainstorm-2-2026-11.md §4.9). Only
/// in memory, only the names; it goes along only in a message the user
/// sends.
class ScreenTrail extends NavigatorObserver {
  ScreenTrail({this.keep = 5});

  /// How many names are kept.
  final int keep;
  final List<String> _names = [];

  /// The app's one trail (MaterialApp.navigatorObservers).
  static final ScreenTrail app = ScreenTrail();

  /// The last screens opened, newest last, without [except] (the
  /// feedback screen itself).
  List<String> recent({String? except}) =>
      [for (final n in _names) if (n != except) n];

  /// Notes [name] as opened now.
  void note(String name) {
    _names.remove(name);
    _names.add(name);
    if (_names.length > keep) _names.removeAt(0);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _noteRoute(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) _noteRoute(newRoute);
  }

  /// A screen that comes back to the front counts as opened again.
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) _noteRoute(previousRoute);
  }

  void _noteRoute(Route<dynamic> route) {
    final name = screenName(route, navigator?.context);
    if (name != null) note(name);
  }
}

/// The name of the screen [route] shows: its own name when it has one,
/// else the type of the widget its builder makes (a page or a bottom
/// sheet; the first page is the app's home), else the route's type. Null
/// for a popup menu and the like.
String? screenName(Route<dynamic> route, BuildContext? context) {
  final named = route.settings.name;
  if (named != null && named != '/') return named;
  if (route is PopupRoute && route is! ModalBottomSheetRoute) {
    return route is DialogRoute ? 'Dialog' : null;
  }
  // The builders only make widgets (no side effects): their type names
  // the screen.
  try {
    if (context != null) {
      if (route is MaterialPageRoute) {
        return route.builder(context).runtimeType.toString();
      }
      if (route is ModalBottomSheetRoute) {
        return route.builder(context).runtimeType.toString();
      }
    }
  } catch (_) {
    // A route that cannot say what it shows: the trail goes without its name.
  }
  return named == '/' ? 'Home' : route.runtimeType.toString();
}
