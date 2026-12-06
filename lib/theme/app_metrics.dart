import 'package:flutter/widgets.dart';

/// Border radii used across FlowBoard components (direction "Grid").
class AppRadii {
  AppRadii._();

  static const avatar = 999.0;

  /// Task cards, buttons, inputs, lanes.
  static const card = 6.0;
  static const button = 6.0;

  /// Priority tags, label chips, checkboxes.
  static const tag = 3.0;

  /// Sheet top corners and dialogs.
  static const sheet = 16.0;

  /// The floating "New task" / "New board" action.
  static const fab = 16.0;

  // Legacy names, removed in the cleanup commit.
  static const cardFull = card;
  static const chip = tag;
  static const modalTop = sheet;
  static const pill = button;
  static const liveBadge = tag;
}

/// Layout breakpoints.
class AppBreakpoints {
  AppBreakpoints._();

  /// At or above this width the app uses the desktop layout: top bar,
  /// side-by-side columns, table boards list, side-panel task sheet.
  static const desktop = 1024.0;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktop;
}
