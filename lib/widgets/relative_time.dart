/// "35 days ago", "yesterday", "just now": how long ago a board changed.
String updatedAgo(DateTime time) {
  final diff = DateTime.now().difference(time);
  String plural(int n, String unit) => '$n $unit${n == 1 ? '' : 's'} ago';
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return plural(diff.inMinutes, 'minute');
  if (diff.inHours < 24) return plural(diff.inHours, 'hour');
  if (diff.inDays == 1) return 'yesterday';
  return plural(diff.inDays, 'day');
}
