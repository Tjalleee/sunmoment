import 'package:flutter/widgets.dart';

/// Group AG (round 6): what [load] gives, read once for the widget's
/// life (again only for another [load]). The source lines read the stored settings (and the whole kept
/// forecast, for the KNMI line) again at every rebuild of the page (a
/// turn of the phone, the keyboard, a selection).
class LoadedOnce<T> extends StatefulWidget {
  final Future<T> Function() load;
  final AsyncWidgetBuilder<T> builder;
  const LoadedOnce({super.key, required this.load, required this.builder});

  @override
  State<LoadedOnce<T>> createState() => _LoadedOnceState<T>();
}

class _LoadedOnceState<T> extends State<LoadedOnce<T>> {
  late Future<T> _future = widget.load();

  @override
  void didUpdateWidget(LoadedOnce<T> old) {
    super.didUpdateWidget(old);
    // Another source (the default ones are the same function each time):
    // read that one.
    if (!identical(old.load, widget.load)) _future = widget.load();
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<T>(future: _future, builder: widget.builder);
}
