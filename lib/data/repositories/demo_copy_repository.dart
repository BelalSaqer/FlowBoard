import '../../domain/failures.dart';
import '../../domain/models/member.dart';
import '../../domain/rules/start_language.dart';

/// The demo boards of guests. Every guest has a copy of their own.
abstract interface class DemoCopyRepository {
  /// Gives [guest] their copy, with the texts in [language], unless they have
  /// had one: boards they deleted stay deleted. Finishes a copy that was
  /// interrupted. Throws an [AppFailure] when it fails.
  Future<void> ensure(Member guest, {required AppLanguage language});

  /// For a guest who has an account now, as [owner]: their copy becomes
  /// ordinary boards, which the weekly clean-up never deletes, and the boards
  /// and cards that name them say who they are now. Can be repeated after an
  /// interruption. Throws an [AppFailure] when it fails.
  Future<void> keep(Member owner, {required AppLanguage language});
}
