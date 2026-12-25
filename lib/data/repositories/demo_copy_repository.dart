import '../../domain/failures.dart';
import '../../domain/models/member.dart';
import '../../domain/rules/start_language.dart';

/// The demo boards of guests. Every guest has a copy of their own.
abstract interface class DemoCopyRepository {
  /// Gives [guest] their copy, with the texts in [language], unless they have
  /// had one: boards they deleted stay deleted. Finishes a copy that was
  /// interrupted. Throws an [AppFailure] when it fails.
  Future<void> ensure(Member guest, {required AppLanguage language});
}
