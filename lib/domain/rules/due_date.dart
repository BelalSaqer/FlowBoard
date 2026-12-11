import '../models/board_column.dart';

/// How close a due date has to be to count as "due soon".
const dueSoonWindow = Duration(days: 2);

// A due date is a day, stored as the moment it starts. The task has until the
// day is over.

DateTime _endOf(DateTime day) => DateTime(day.year, day.month, day.day + 1);

/// Not done, and the day it was due is over.
bool isOverdue({required DateTime? dueDate, required BoardColumnId column, required DateTime now}) =>
    dueDate != null && column != BoardColumnId.done && !now.isBefore(_endOf(dueDate));

/// Not done, not overdue, and due within [dueSoonWindow].
bool isDueSoon({required DateTime? dueDate, required BoardColumnId column, required DateTime now}) =>
    dueDate != null &&
    column != BoardColumnId.done &&
    now.isBefore(_endOf(dueDate)) &&
    dueDate.difference(now) <= dueSoonWindow;
