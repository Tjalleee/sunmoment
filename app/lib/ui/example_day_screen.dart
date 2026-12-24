// Afgewezen 1485 (review repo, herbeoordeling 18 Dec 2026): "Zo ziet een
// dag eruit" from the welcome screen, before anything is filled in. It is
// labelled as an example, uses fixed times and shows no amounts: a saving
// that is not the user's own is never shown.
library;

import 'package:flutter/material.dart';

import '../core/place_clock.dart' show hhmm;
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'content_width.dart';

class ExampleDayScreen extends StatelessWidget {
  const ExampleDayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String at(int h) => hhmm(DateTime(2000, 1, 1, h));
    return Scaffold(
      // F3 (verbeteringen ronde 2): as the app's other screens: the title
      // wraps at large text instead of being cut off, the text column
      // stays readable on a tablet, and the last line stays above the
      // gesture bar (Android 15 edge to edge).
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.voorbeeldKnop)),
          readable: true),
      body: ContentWidth(
        readable: true,
        child: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Card(
            key: const ValueKey('voorbeeld_kaart'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(
                    key: const ValueKey('voorbeeld_label'),
                    avatar: const AppIcon(Icons.info_outline),
                    label: Text(S.voorbeeldLabel),
                  ),
                  const SizedBox(height: 12),
                  Text(S.voorbeeldDag(at(11), at(15)),
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Text(S.voorbeeldRegel(S.wasmachine, at(11))),
                  const SizedBox(height: 4),
                  Text(S.voorbeeldRegel(S.vaatwasser, at(13))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(S.voorbeeldUitleg,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
      ),
    );
  }
}
