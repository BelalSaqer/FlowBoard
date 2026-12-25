/// The app's public address, for invite links and the privacy page.
///
/// Links made before the move use the old address, flowboard-app-7539.web.app.
/// They still work: that site redirects here, and [boardIdFromInvite] ignores
/// the host.
const inviteHost = 'flowboard-app.web.app';

const _path = '/join/';

String inviteLink(String boardId) => '$inviteHost$_path$boardId';

/// The board id if [link] is an invite link, otherwise null.
String? boardIdFromLink(Uri link) => switch ([...link.pathSegments.where((s) => s.isNotEmpty)]) {
  ['join', final id] when !id.contains('/') => id,
  _ => null,
};

/// The board id in [input]: a whole invite link (with or without `https://`)
/// or just the id. Null when there is nothing to use.
String? boardIdFromInvite(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  final at = text.indexOf(_path);
  if (at == -1) return text;
  final id = text.substring(at + _path.length).split(RegExp('[/?#]')).first.trim();
  return id.isEmpty ? null : id;
}
