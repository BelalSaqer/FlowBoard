import 'package:intl/intl.dart';

import '../l10n/l10n.dart';

/// Dates and times as the app writes them. Arabic puts the day first, and uses
/// the digits 0 to 9 like the rest of the app (see `FlowBoardApp`).
extension Dates on AppLocalizations {
  String _format(DateTime date, {required String en, required String ar}) =>
      DateFormat(localeName == 'ar' ? ar : en, localeName).format(date);

  /// "Sep 18"
  String dayMonth(DateTime date) => _format(date, en: 'MMM d', ar: 'd MMM');

  /// "Sep 18, 2026"
  String dayMonthYear(DateTime date) => _format(date, en: 'MMM d, y', ar: 'd MMM y');

  /// "Fri, 18 Sep 2026"
  String weekdayDate(DateTime date) => _format(date, en: 'EEE, d MMM y', ar: 'EEE، d MMM y');

  /// "Sep 18, 14:05"
  String dayMonthTime(DateTime date) => _format(date, en: 'MMM d, HH:mm', ar: 'd MMM، HH:mm');

  /// "14:05"
  String clockTime(DateTime date) => _format(date, en: 'HH:mm', ar: 'HH:mm');

  /// "F" for Friday, under the bars of a chart.
  String weekdayInitial(DateTime date) => _format(date, en: 'EEEEE', ar: 'EEEEE');
}
