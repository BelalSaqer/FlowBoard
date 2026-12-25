import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier, VoidCallback, debugPrint, kIsWeb;
import 'package:flutter/widgets.dart' show RouteInformation, WidgetsBinding, WidgetsBindingObserver;

import '../domain/rules/invite_link.dart';

final _waiting = ValueNotifier<String?>(null);
bool _cameByInvite = false;

/// The board of an invite link that nobody has acted on yet.
ValueListenable<String?> get waitingInvite => _waiting;

/// Whether an invite link has opened the app since it started.
bool get cameByInvite => _cameByInvite;

/// Reads and clears [waitingInvite], so a link is only ever acted on once.
String? takeWaitingInvite() {
  final id = _waiting.value;
  _waiting.value = null;
  return id;
}

/// True if [link] is an invite link, which then waits in [waitingInvite].
bool _open(Uri? link) {
  final boardId = link == null ? null : boardIdFromLink(link);
  if (boardId == null) return false;
  _cameByInvite = true;
  _waiting.value = boardId;
  return true;
}

/// For the web: must be the very first thing in main(). Flutter soon sets the
/// address bar back to "/", and the link would be lost.
void captureInitialDeepLink() {
  if (!kIsWeb) return;
  try {
    _open(Uri.base);
  } on Object catch (e) {
    debugPrint('captureInitialDeepLink: failed to parse Uri.base: $e');
  }
}

/// For Android: the link that started the app, and those that come while it is
/// open. Call it before `runApp`: Flutter asks its own navigator otherwise,
/// which has no such page. Returns how to stop.
VoidCallback listenForDeepLinks() {
  if (kIsWeb) return () {};
  final binding = WidgetsBinding.instance;
  final links = _DeepLinks();
  _open(Uri.tryParse(binding.platformDispatcher.defaultRouteName));
  binding.addObserver(links);
  return () => binding.removeObserver(links);
}

class _DeepLinks with WidgetsBindingObserver {
  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async => _open(routeInformation.uri);
}
