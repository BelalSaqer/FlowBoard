import '../app_message.dart';
import '../models/member.dart';

/// Finds who a CSV row's "Assignee" cell means, by exact name, ignoring case.
///
/// An empty cell means nobody was named, so the task quietly goes to
/// [importer]. A name that doesn't point to exactly one member comes back with
/// a warning, because a person should look at it:
/// - no such member: the task goes to [importer];
/// - several members with that name: it goes to the first.
({Member assignee, AppMessage? warning}) resolveImportAssignee(
  String name, {
  required List<Member> members,
  required Member importer,
}) {
  if (name.isEmpty) return (assignee: importer, warning: null);
  final matches = members.where((m) => m.name.toLowerCase() == name.toLowerCase()).toList();
  return switch (matches) {
    [] => (assignee: importer, warning: AppMessage(MessageCode.importNoMember, value: name)),
    [final only] => (assignee: only, warning: null),
    [final first, ...] => (
      assignee: first,
      warning: AppMessage(MessageCode.importSeveralMembers, value: name, count: matches.length),
    ),
  };
}
