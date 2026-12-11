import 'package:material_ui/material_ui.dart';

/// The app's navigator and messenger, for the two things that happen outside
/// any one screen: opening a board from an invite link, and showing a failure
/// after the screen that caused it has closed.
final navigatorKey = GlobalKey<NavigatorState>();
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
