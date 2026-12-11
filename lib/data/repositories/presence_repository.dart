import '../../domain/failures.dart';
import '../../domain/models/member.dart';
import '../../domain/models/presence_entry.dart';

/// Who has a board open. Firestore can't tell when someone disconnects, so
/// each viewer repeats "still here", and readers ignore entries that have gone
/// quiet (`domain/rules/presence.dart`).
///
/// Methods throw an [AppFailure] when they fail, and the stream sends one.
abstract interface class PresenceRepository {
  /// Everyone with an entry on the board, gone quiet or not.
  Stream<List<PresenceEntry>> watch(String boardId);

  /// Says [member] is viewing the board right now.
  Future<void> beat(String boardId, Member member);

  /// Removes the member's entry.
  Future<void> leave(String boardId, String memberId);
}
