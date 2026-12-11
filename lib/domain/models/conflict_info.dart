import 'member.dart';

/// Someone else saved this task while it was open here. The sheet shows the
/// latest version and says so, instead of replacing the text silently.
class ConflictInfo {
  final Member editedBy;
  final DateTime at;

  const ConflictInfo({required this.editedBy, required this.at});

  String get message => '${editedBy.name} also edited this card — showing the latest version';

  @override
  bool operator ==(Object other) => other is ConflictInfo && other.editedBy == editedBy && other.at == at;

  @override
  int get hashCode => Object.hash(editedBy, at);
}
