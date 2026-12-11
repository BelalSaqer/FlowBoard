import 'dart:math' show min;

/// Initials for an avatar: the first letters of the first two words, or the
/// first two letters of a single word.
String initialsFor(String name) {
  final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, min(2, parts.first.length)).toUpperCase();
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

final _username = RegExp(r'^[a-z0-9_]{3,20}$');

/// Usernames are case-insensitive and stored in lower case.
String normalizeUsername(String input) => input.trim().toLowerCase();

/// Whether [normalized] is allowed. `firestore.rules` checks the same pattern.
bool isValidUsername(String normalized) => _username.hasMatch(normalized);
