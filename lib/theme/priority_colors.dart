import 'package:material_ui/material_ui.dart';

import '../domain/models/priority.dart';
import 'app_colors.dart';

/// Grid priority codes: P1 High, P2 Medium, P3 Low. Priority is always shown
/// with the code, never by colour alone.
extension PriorityDisplay on Priority {
  String get code => switch (this) {
    Priority.high => 'P1',
    Priority.medium => 'P2',
    Priority.low => 'P3',
  };
}

/// Fill, border and text colours for a priority tag.
class PriorityStyle {
  final Color fill;
  final Color border;
  final Color text;
  const PriorityStyle({required this.fill, required this.border, required this.text});
}

/// P1 is filled with ink; P2 is outlined in ink; P3 is outlined in
/// lineStrong with muted text.
PriorityStyle priorityStyleFor(Priority priority, AppColors c) {
  switch (priority) {
    case Priority.high:
      return PriorityStyle(fill: c.ink, border: c.ink, text: c.canvas);
    case Priority.medium:
      return PriorityStyle(fill: Colors.transparent, border: c.ink, text: c.ink);
    case Priority.low:
      return PriorityStyle(fill: Colors.transparent, border: c.lineStrong, text: c.muted);
  }
}
