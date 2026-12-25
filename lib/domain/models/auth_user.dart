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

  const AuthUser({
    required this.uid,
    this.email,
    this.emailVerified = false,
    this.displayName,
    this.isAnonymous = false,
  });

  @override
  bool operator ==(Object other) =>
      other is AuthUser &&
      other.uid == uid &&
      other.email == email &&
      other.emailVerified == emailVerified &&
      other.displayName == displayName &&
      other.isAnonymous == isAnonymous;

  @override
  int get hashCode => Object.hash(uid, email, emailVerified, displayName, isAnonymous);
}
