import '../models/member.dart';
import '../models/presence_entry.dart';

/// How often an open board says "still here".
const presenceBeat = Duration(seconds: 12);

/// How long without a beat before someone counts as gone. Two beats, so one
/// that is late or lost doesn't make them flicker.
const presenceStaleAfter = Duration(seconds: 25);

/// How often the list is checked for people who went quiet.
const presenceSweep = Duration(seconds: 8);

/// The people in [entries] seen recently enough to count as viewing. No time
/// means this device has just sent its own beat and the server hasn't
/// confirmed it yet, which is as recent as it gets.
List<Member> activeMembers(Iterable<PresenceEntry> entries, {required DateTime now}) {
  final cutoff = now.subtract(presenceStaleAfter);
  return [
    for (final entry in entries)
      if (entry.lastActiveAt?.isAfter(cutoff) ?? true) entry.member,
  ];
}
