import 'package:flutter/widgets.dart';

/// Border radii used across FlowBoard components (direction "Grid").
class AppRadii {
  AppRadii._();

  /// Task cards, buttons, inputs, lanes.
  static const card = 6.0;
  static const button = 6.0;

  /// Priority tags, label chips, checkboxes.
  static const tag = 3.0;

  /// Sheet top corners and dialogs.
  static const sheet = 16.0;

  /// The floating "New task" / "New board" action.
  static const fab = 16.0;
}

/// Which of the two layouts fits.
class AppBreakpoints {
  AppBreakpoints._();

  /// The least room for the desktop layout: top bar, side-by-side columns, table
  /// boards list, side-panel task sheet. A phone held sideways is too low for it.
  static const _desktop = Size(840, 480);

  /// How wide a page of the phone layout gets. On what is wider it is centred.
  static const phonePage = 640.0;

  /// Larger text needs more room, so it counts as a smaller window, as when
  /// zooming in a browser.
  static bool isDesktop(BuildContext context) {
    final room = MediaQuery.sizeOf(context) / MediaQuery.textScalerOf(context).scale(1);
    return room.width >= _desktop.width && room.height >= _desktop.height;
  }
}
