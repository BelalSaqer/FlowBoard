import '../l10n/l10n.dart';

/// "35 days ago", "yesterday", "just now": how long ago a board changed.
String updatedAgo(AppLocalizations l10n, DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return l10n.justNow;
  if (diff.inMinutes < 60) return l10n.minutesAgo(diff.inMinutes);
  if (diff.inHours < 24) return l10n.hoursAgo(diff.inHours);
  if (diff.inDays == 1) return l10n.yesterdayAgo;
  return l10n.daysAgo(diff.inDays);
}

/// [updatedAgo] in fewer letters: "5m ago".
String shortAgo(AppLocalizations l10n, DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return l10n.justNow;
  if (diff.inMinutes < 60) return l10n.minutesAgoShort(diff.inMinutes);
  if (diff.inHours < 24) return l10n.hoursAgoShort(diff.inHours);
  if (diff.inDays == 1) return l10n.yesterdayAgo;
  return l10n.daysAgoShort(diff.inDays);
}
