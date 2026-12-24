import 'package:flutter/widgets.dart';

/// u2a11y (D65): a section title as a heading node of its own. Inside a
/// card or a list item (both merge their texts into one node) a plain
/// title, or a header flag without a container, is read as part of one
/// long label: the screen reader heard "Plan voor vandaag" and "Komende
/// dagen" before the act, and heading navigation never found them.
class SectionHeading extends StatelessWidget {
  final Widget child;
  const SectionHeading({super.key, required this.child});

  @override
  Widget build(BuildContext context) =>
      Semantics(container: true, header: true, child: child);
}
