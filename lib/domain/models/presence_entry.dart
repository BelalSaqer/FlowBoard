import 'member.dart';

/// Someone who has a board open, and when they last said so.
class PresenceEntry {
  final Member member;

  /// Null for a moment after a local write, until the server sets the time.
  final DateTime? lastActiveAt;

  const PresenceEntry({required this.member, this.lastActiveAt});

  @override
  bool operator ==(Object other) =>
      other is PresenceEntry && other.member == member && other.lastActiveAt == lastActiveAt;

  @override
  int get hashCode => Object.hash(member, lastActiveAt);
}
