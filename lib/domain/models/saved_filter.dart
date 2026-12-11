import '../rules/task_filter.dart';
import 'priority.dart';

/// A search filter saved under a name. Kept on this device, per board: it is
/// a convenience for one person, and assignee ids only mean something within
/// one board.
class SavedFilter {
  final String name;

  /// Without a text query: only the filter buttons are saved.
  final TaskFilter filter;

  const SavedFilter({required this.name, required this.filter});

  Map<String, dynamic> toJson() => {
    'name': name,
    'priorities': [for (final p in filter.priorities) p.name],
    'assigneeIds': filter.assigneeIds.toList(),
    'overdue': filter.overdue,
    'dueSoon': filter.dueSoon,
  };

  factory SavedFilter.fromJson(Map<String, dynamic> json) => SavedFilter(
    name: json['name'] as String,
    filter: TaskFilter(
      priorities: {
        for (final p in (json['priorities'] as List<dynamic>? ?? []))
          Priority.values.firstWhere((v) => v.name == p, orElse: () => Priority.medium),
      },
      assigneeIds: {for (final a in (json['assigneeIds'] as List<dynamic>? ?? [])) a as String},
      overdue: json['overdue'] as bool? ?? false,
      dueSoon: json['dueSoon'] as bool? ?? false,
    ),
  );

  @override
  bool operator ==(Object other) => other is SavedFilter && other.name == name && other.filter == filter;

  @override
  int get hashCode => Object.hash(name, filter);
}
