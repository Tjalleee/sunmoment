// R3-D (review 6, §3.24): the one form of "a small note" on Today.
library;

import 'package:flutter/material.dart';

/// A **note**: anything you can tap away or that only tells something. A
/// flat field with a thin edge, so it does not fall away against the page
/// (it was 1.07:1) and does not look like a card (white, an action of its
/// own). Inner room: 12 dp.
BoxDecoration noteBox(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return BoxDecoration(
    color: scheme.surfaceContainer,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: scheme.outlineVariant),
  );
}
