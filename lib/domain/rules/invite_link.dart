/// The app's public address, as shown in invite links.
const inviteHost = 'flowboard-app-7539.web.app';

const _path = '/join/';

String inviteLink(String boardId) => '$inviteHost$_path$boardId';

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
