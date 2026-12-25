/// The signed-in account.
class AuthUser {
  final String uid;
  final String? email;

  /// Whether they have shown that [email] is theirs. Google has done that for
  /// its accounts.
  final bool emailVerified;
  final String? displayName;

  /// True for guests.
  final bool isAnonymous;

  /// How they can sign in, and so confirm that it is them.
  final bool hasPassword;
  final bool hasGoogle;

  const AuthUser({
    required this.uid,
    this.email,
    this.emailVerified = false,
    this.displayName,
    this.isAnonymous = false,
    this.hasPassword = false,
    this.hasGoogle = false,
  });

  /// The same account without what may change while someone is at work: a new
  /// address, or one that is verified now, is no reason to start over.
  AuthUser get identity => AuthUser(uid: uid, displayName: displayName, isAnonymous: isAnonymous);

  @override
  bool operator ==(Object other) =>
      other is AuthUser &&
      other.uid == uid &&
      other.email == email &&
      other.emailVerified == emailVerified &&
      other.displayName == displayName &&
      other.isAnonymous == isAnonymous &&
      other.hasPassword == hasPassword &&
      other.hasGoogle == hasGoogle;

  @override
  int get hashCode => Object.hash(uid, email, emailVerified, displayName, isAnonymous, hasPassword, hasGoogle);
}
