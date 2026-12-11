import '../models/board_column.dart';

/// How close a due date has to be to count as "due soon".
const dueSoonWindow = Duration(days: 2);

/// Past its date and not done.
bool isOverdue({required DateTime? dueDate, required BoardColumnId column, required DateTime now}) =>
    dueDate != null && column != BoardColumnId.done && dueDate.isBefore(now);

/// Not done, not overdue, and due within [dueSoonWindow].
bool isDueSoon({required DateTime? dueDate, required BoardColumnId column, required DateTime now}) =>
    dueDate != null &&
    column != BoardColumnId.done &&
    !dueDate.isBefore(now) &&
    dueDate.difference(now) <= dueSoonWindow;
